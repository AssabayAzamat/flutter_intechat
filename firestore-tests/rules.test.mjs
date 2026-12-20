// Run from the repo root:
// firebase emulators:exec --only firestore,storage --project demo-intechat "npm --prefix firestore-tests test"
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  arrayRemove, arrayUnion, collection, increment, deleteDoc, deleteField, doc, getDoc, getDocs, query,
  runTransaction, serverTimestamp, setDoc, updateDoc, where, writeBatch,
} from 'firebase/firestore';
import { getBytes, ref, uploadBytes } from 'firebase/storage';

let env;
const as = (uid) => env.authenticatedContext(uid).firestore();
const anon = () => env.unauthenticatedContext().firestore();

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-intechat',
    firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') },
    storage: { rules: readFileSync(new URL('../storage.rules', import.meta.url), 'utf8') },
  });
});
after(() => env.cleanup());

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'users/alice'), { id: 'alice', username: 'alice', name: 'A' });
    await setDoc(doc(db, 'usernames/alice'), { uid: 'alice' });
    await setDoc(doc(db, 'chats/alice_bob'), { participants: ['alice', 'bob'], lastMessage: '' });
    await setDoc(doc(db, 'chats/group1'), {
      isGroup: true, participants: ['alice', 'bob', 'carol'], admins: ['alice'],
      createdBy: 'alice', participantsMap: { alice: {}, bob: {}, carol: {} },
    });
    await setDoc(doc(db, 'channels/dev'), { memberIds: ['alice'] });
    await setDoc(doc(db, 'community_conferences/c1'), { hostId: 'alice', interestedUserIds: [], title: 't' });
  });
});

test('signed-out users see nothing', async () => {
  for (const path of ['users/alice', 'usernames/alice', 'chats/alice_bob', 'channels/dev', 'community_conferences/c1']) {
    await assertFails(getDoc(doc(anon(), path)));
  }
});

test('registration reserves the username with the profile', async () => {
  const db = as('dan');
  await assertSucceeds(getDoc(doc(db, 'usernames/dan')));
  await assertSucceeds(getDocs(query(collection(db, 'users'), where('username', '==', 'dan'))));
  await assertFails(setDoc(doc(db, 'users/dan'), { id: 'dan', username: 'dan' }));
  await assertSucceeds(runTransaction(db, async (t) => {
    await t.get(doc(db, 'usernames/dan'));
    t.set(doc(db, 'usernames/dan'), { uid: 'dan' });
    t.set(doc(db, 'users/dan'), { id: 'dan', username: 'dan' });
  }));
});

test('taken usernames and other profiles are protected', async () => {
  const db = as('dan');
  await assertFails(setDoc(doc(db, 'usernames/alice'), { uid: 'dan' }));
  await assertFails(deleteDoc(doc(db, 'usernames/alice')));
  await assertFails(setDoc(doc(db, 'users/dan'), { id: 'dan', username: 'alice' }));
  await assertFails(updateDoc(doc(db, 'users/alice'), { name: 'x' }));
});

test('profile edit and rename', async () => {
  const db = as('alice');
  await assertSucceeds(updateDoc(doc(db, 'users/alice'), { name: 'New' }));
  await assertFails(updateDoc(doc(db, 'users/alice'), { username: 'unreserved' }));
  const batch = writeBatch(db);
  batch.set(doc(db, 'usernames/alice2'), { uid: 'alice' });
  batch.delete(doc(db, 'usernames/alice'));
  batch.update(doc(db, 'users/alice'), { username: 'alice2' });
  await assertSucceeds(batch.commit());
});

test('outsiders cannot read or write a chat', async () => {
  const db = as('eve');
  await assertFails(getDoc(doc(db, 'chats/alice_bob')));
  await assertFails(getDocs(collection(db, 'chats')));
  await assertFails(getDocs(collection(db, 'chats/alice_bob/messages')));
  await assertFails(setDoc(doc(db, 'chats/alice_bob/messages/m'), { senderId: 'eve', text: 'hi' }));
  await assertFails(updateDoc(doc(db, 'chats/group1'), { participants: arrayUnion('eve') }));
  await assertFails(getDoc(doc(db, 'chats/alice_dan')));
});

test('direct chat: open, create, send, list', async () => {
  const db = as('alice');
  await assertSucceeds(getDoc(doc(db, 'chats/alice_dan')));
  await assertSucceeds(setDoc(doc(db, 'chats/alice_dan'), { participants: ['alice', 'dan'] }));
  await assertSucceeds(setDoc(doc(db, 'chats/alice_bob/messages/m'), { senderId: 'alice', text: 'hi' }));
  await assertSucceeds(updateDoc(doc(db, 'chats/alice_bob'), { lastMessage: 'hi', lastMessageTime: serverTimestamp() }));
  await assertSucceeds(getDocs(query(collection(db, 'chats'), where('participants', 'array-contains', 'alice'))));
  await assertSucceeds(getDocs(collection(db, 'chats/alice_bob/messages')));
  await assertSucceeds(setDoc(doc(db, 'chats/alice_bob'), { userSettings: { alice: { isPinned: true } } }, { merge: true }));
});

test('no impersonation or forged notices', async () => {
  const db = as('bob');
  await assertFails(setDoc(doc(db, 'chats/alice_bob/messages/m'), { senderId: 'alice', text: 'x' }));
  await assertFails(setDoc(doc(db, 'chats/group1/messages/m'), { senderId: 'system', isSystem: true, text: 'x' }));
  await assertFails(setDoc(doc(db, 'chats/alice_bob'), { userSettings: { alice: { isMuted: true } } }, { merge: true }));
});

test('group: member can leave but not manage', async () => {
  const db = as('bob');
  const ref = doc(db, 'chats/group1');
  await assertFails(updateDoc(ref, { groupName: 'x' }));
  await assertFails(updateDoc(ref, { admins: ['bob'] }));
  await assertFails(updateDoc(ref, { participants: ['alice', 'bob'] }));
  await assertSucceeds(runTransaction(db, async (t) => {
    await t.get(ref);
    t.update(ref, { participants: ['alice', 'carol'], participantsMap: { alice: {}, carol: {} }, admins: ['alice'] });
    t.set(doc(db, 'chats/group1/messages/left'), { senderId: 'system', isSystem: true, text: 'left' });
  }));
});

test('group: creator creates, admin manages', async () => {
  const db = as('alice');
  await assertSucceeds(setDoc(doc(db, 'chats/newgroup'), {
    isGroup: true, participants: ['alice', 'bob'], admins: ['alice'], createdBy: 'alice',
  }));
  const ref = doc(db, 'chats/group1');
  await assertSucceeds(updateDoc(ref, { groupName: 'x', groupDescription: 'y' }));
  await assertSucceeds(runTransaction(db, async (t) => {
    await t.get(ref);
    t.update(ref, { participants: ['alice', 'bob'], participantsMap: { alice: {}, bob: {} }, admins: ['alice'] });
    t.set(doc(db, 'chats/group1/messages/removed'), { senderId: 'system', isSystem: true, text: 'removed' });
  }));
});

test('channels: join, post, but no edits of the channel', async () => {
  const db = as('bob');
  const ref = doc(db, 'channels/dev');
  await assertSucceeds(updateDoc(ref, { memberIds: arrayUnion('bob') }));
  await assertSucceeds(updateDoc(ref, { memberIds: arrayRemove('bob') }));
  await assertFails(updateDoc(ref, { memberIds: arrayRemove('alice') }));
  await assertFails(updateDoc(ref, { name: 'x' }));
  await assertFails(deleteDoc(ref));
  await assertSucceeds(setDoc(doc(db, 'channels/dev/messages/m'), { senderId: 'bob', text: 'hi' }));
  await assertSucceeds(updateDoc(ref, { lastMessageText: 'hi', lastMessageTime: serverTimestamp(), lastMessageSenderId: 'bob' }));
  await assertSucceeds(setDoc(doc(db, 'channels/new'), { memberIds: [] }));
});

test('conferences: only the host edits or deletes', async () => {
  const ref = doc(as('bob'), 'community_conferences/c1');
  await assertFails(deleteDoc(ref));
  await assertFails(updateDoc(ref, { title: 'x' }));
  await assertFails(updateDoc(ref, { interestedUserIds: ['carol'] }));
  await assertSucceeds(updateDoc(ref, { interestedUserIds: ['bob'] }));
  await assertSucceeds(updateDoc(doc(as('alice'), 'community_conferences/c1'), { title: 'x' }));
  await assertSucceeds(deleteDoc(doc(as('alice'), 'community_conferences/c1')));
});

test('unread counters and channel read marks', async () => {
  const bob = as('bob');
  await assertSucceeds(updateDoc(doc(bob, 'chats/alice_bob'), { 'unread.alice': increment(1), lastMessage: 'x' }));
  await assertSucceeds(updateDoc(doc(as('alice'), 'chats/alice_bob'), { 'unread.alice': 0 }));
  await assertFails(updateDoc(doc(as('eve'), 'chats/alice_bob'), { 'unread.alice': 0 }));
  await assertSucceeds(setDoc(doc(bob, 'users/bob/channelReads/dev'), { lastReadAt: serverTimestamp() }));
  await assertFails(getDoc(doc(as('eve'), 'users/bob/channelReads/dev')));
});

test('storage: chat files are for members, group photos for admins', async () => {
  const bytes = new Uint8Array([1, 2, 3]);
  const put = (uid, path, contentType = 'image/png') =>
    uploadBytes(ref(env.authenticatedContext(uid).storage(), path), bytes, { contentType });
  await assertSucceeds(put('bob', 'chats/alice_bob/a.png'));
  await assertFails(put('eve', 'chats/alice_bob/b.png'));
  await assertFails(getBytes(ref(env.authenticatedContext('eve').storage(), 'chats/alice_bob/a.png')));
  await assertSucceeds(put('alice', 'group_icons/group1/i.png'));
  await assertFails(put('bob', 'group_icons/group1/j.png'));
  await assertFails(put('alice', 'group_icons/group1/k.txt', 'text/plain'));
  await assertSucceeds(put('alice', 'profile_photos/profile_alice_1.jpg', 'image/jpeg'));
  await assertFails(put('bob', 'profile_photos/profile_alice_2.jpg', 'image/jpeg'));
  await assertSucceeds(put('bob', 'channels/dev/f.bin', 'application/octet-stream'));
});

test('group: the only admin hands over while leaving', async () => {
  const db = as('alice');
  const ref = doc(db, 'chats/group1');
  await assertSucceeds(runTransaction(db, async (t) => {
    await t.get(ref);
    t.update(ref, { participants: ['bob', 'carol'], participantsMap: { bob: {}, carol: {} }, admins: ['bob'] });
    t.set(doc(db, 'chats/group1/messages/left'), { senderId: 'system', isSystem: true, text: 'left' });
  }));
});

test('group: leaving with the batch the app sends', async () => {
  const leave = (uid, admins) => {
    const db = as(uid);
    const batch = writeBatch(db);
    batch.update(doc(db, 'chats/group1'), {
      participants: arrayRemove(uid), [`participantsMap.${uid}`]: deleteField(), admins,
    });
    batch.set(doc(db, `chats/group1/messages/left-${uid}`), { senderId: 'system', isSystem: true, text: 'left' });
    return batch.commit();
  };
  await assertFails(leave('bob', ['bob']));
  await assertSucceeds(leave('bob', ['alice']));
  await assertSucceeds(leave('alice', ['carol']));
});
