import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:it_hub/features/calls/call_service.dart';

void main() {
  test('a call rings for the callee, then is accepted and ended', () async {
    final service = CallService(FakeFirebaseFirestore());
    final id = await service.start(callerId: 'a', calleeId: 'b', video: true);

    final forB = await service.incoming('b').first;
    expect(forB.single.id, id);
    expect(forB.single.video, isTrue);
    expect(forB.single.callerId, 'a');
    expect(await service.incoming('a').first, isEmpty);

    await service.accept(id);
    expect((await service.watch(id).first).status, CallStatus.accepted);
    expect(await service.incoming('b').first, isEmpty);

    await service.end(id);
    expect((await service.watch(id).first).status, CallStatus.ended);
  });

  test('a declined call stops ringing', () async {
    final service = CallService(FakeFirebaseFirestore());
    final id = await service.start(callerId: 'a', calleeId: 'b', video: false);
    await service.decline(id);
    expect((await service.watch(id).first).status, CallStatus.declined);
    expect(await service.incoming('b').first, isEmpty);
  });

  test('a call stops ringing after the ring time', () {
    final now = DateTime(2026, 12, 21, 12);
    Call call(CallStatus status, Duration age) => Call(
      id: 'x',
      callerId: 'a',
      calleeId: 'b',
      video: false,
      status: status,
      createdAt: now.subtract(age),
    );
    expect(
      call(CallStatus.ringing, const Duration(seconds: 10)).isRinging(now),
      isTrue,
    );
    expect(call(CallStatus.ringing, ringTime).isRinging(now), isFalse);
    expect(
      call(CallStatus.accepted, const Duration(seconds: 1)).isRinging(now),
      isFalse,
    );
  });
}
