import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:it_hub/features/reminders/reminder_service.dart';

void main() {
  test('a device registers and unregisters its token', () async {
    final db = FakeFirebaseFirestore();
    final service = ReminderService(
      db: db,
      askPermission: () async => true,
      token: () async => 'tok1',
    );
    expect(await service.isEnabled('u'), isFalse);
    expect(await service.enable('u'), isTrue);
    expect(await service.isEnabled('u'), isTrue);
    final tokens = await db.collection('users/u/fcmTokens').get();
    expect(tokens.docs.single.id, 'tok1');
    await service.disable('u');
    expect(await service.isEnabled('u'), isFalse);
  });

  test('nothing is stored when permission is refused', () async {
    final db = FakeFirebaseFirestore();
    final service = ReminderService(
      db: db,
      askPermission: () async => false,
      token: () async => 'tok1',
    );
    expect(await service.enable('u'), isFalse);
    expect((await db.collection('users/u/fcmTokens').get()).docs, isEmpty);
  });

  test('no token means reminders cannot be enabled', () async {
    final service = ReminderService(
      db: FakeFirebaseFirestore(),
      askPermission: () async => true,
      token: () async => null,
    );
    expect(await service.enable('u'), isFalse);
  });
}
