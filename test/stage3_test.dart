import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:it_hub/core/data/message_pager.dart';
import 'package:it_hub/core/users/user_cache.dart';
import 'package:it_hub/core/widgets/avatar.dart';
import 'package:it_hub/features/chat/data/message_service.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  test('a group never loses its last admin', () {
    expect(succeedAdmins(['a'], ['b', 'c'], 'a'), ['b']);
    expect(succeedAdmins(['a', 'c'], ['b', 'c'], 'a'), ['c']);
    expect(succeedAdmins(['a'], ['a2'], 'x'), ['a']);
    expect(succeedAdmins(['a'], [], 'a'), isEmpty);
  });

  late FakeFirebaseFirestore db;

  CollectionReference<Map<String, dynamic>> messages() =>
      db.collection('chats/c/messages');

  Future<void> post(int minute) => messages().doc('m$minute').set({
    'timestamp': Timestamp.fromDate(DateTime(2026, 1, 1, 0, minute)),
  });

  setUp(() => db = FakeFirebaseFirestore());

  List<String> ids(MessagePager pager) => [for (final d in pager.docs) d.id];

  List<String> range(int newest, int oldest) => [
    for (var i = newest; i >= oldest; i--) 'm$i',
  ];

  test('pages back through history without gaps or repeats', () async {
    for (var i = 1; i <= 25; i++) {
      await post(i);
    }
    var newest = 0;
    final pager = MessagePager(
      messages(),
      pageSize: 10,
      onNewest: () => newest++,
    );
    await pager.start();
    await settle();
    expect(ids(pager), range(25, 16));
    expect(pager.hasMore, isTrue);

    // A new message extends the window instead of pushing an old one out.
    await post(26);
    await settle();
    expect(ids(pager), range(26, 16));
    expect(newest, 2);

    await pager.loadMore();
    await pager.loadMore();
    expect(ids(pager), range(26, 1));
    expect(pager.hasMore, isFalse);
    expect(newest, 2, reason: 'history is not a new message');
    pager.dispose();
  });

  test('a short history stays fully live', () async {
    final pager = MessagePager(messages(), pageSize: 10);
    await pager.start();
    await settle();
    expect(pager.docs, isEmpty);
    expect(pager.hasMore, isFalse);

    await post(1);
    await settle();
    expect(ids(pager), ['m1']);
    pager.dispose();
  });

  test('a profile is shared and follows changes', () async {
    await db.doc('users/u').set({'name': 'Old'});
    final cache = UserCache(db);
    final first = cache.watch('u');
    expect(identical(first, cache.watch('u')), isTrue);
    expect((await cache.get('u'))!['name'], 'Old');

    await db.doc('users/u').update({'name': 'New'});
    await settle();
    expect(first.value!['name'], 'New');

    cache.clear();
    expect(identical(first, cache.watch('u')), isFalse);
  });

  testWidgets('no photo shows initials, no request', (tester) async {
    expect(initials('  bob   test smith '), 'BT');
    expect(initials(''), '');
    await tester.pumpWidget(
      const MaterialApp(home: Avatar(name: 'Alice Test')),
    );
    expect(find.text('AT'), findsOneWidget);
  });
}
