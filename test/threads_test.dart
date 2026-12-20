import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:it_hub/features/threads/thread_service.dart';

void main() {
  test('replies are counted, ordered and a question can be solved', () async {
    final db = FakeFirebaseFirestore();
    final message = db.collection('channels').doc('c').collection('messages');
    await message.doc('m').set({'senderId': 'asker', 'text': 'How?'});
    final service = ThreadService(db);

    Future<void> reply(String text) => service.reply(
      channelId: 'c',
      messageId: 'm',
      senderId: 'u',
      senderName: 'U',
      text: text,
    );
    await reply('first');
    await reply('second');

    final replies = await service.replies('c', 'm').first;
    expect(replies.map((r) => r.text), ['first', 'second']);
    expect((await message.doc('m').get()).data()!['replyCount'], 2);

    await service.setSolved('c', 'm', solved: true);
    expect((await message.doc('m').get()).data()!['solved'], isTrue);
    await service.setSolved('c', 'm', solved: false);
    expect((await message.doc('m').get()).data()!['solved'], isFalse);
  });

  test('an empty reply is refused and labels read well', () async {
    final service = ThreadService(FakeFirebaseFirestore());
    expect(
      service.reply(
        channelId: 'c',
        messageId: 'm',
        senderId: 'u',
        senderName: 'U',
        text: '  ',
      ),
      throwsArgumentError,
    );
    expect(replyLabel(0), 'Reply');
    expect(replyLabel(1), '1 reply');
    expect(replyLabel(5), '5 replies');
  });
}
