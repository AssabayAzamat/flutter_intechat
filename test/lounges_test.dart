import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:it_hub/features/lounges/lounge_service.dart';

void main() {
  test('lounges are opened, listed newest first and closed', () async {
    final service = LoungeService(FakeFirebaseFirestore());
    await service.create(hostId: 'a', title: ' Flutter talk ', topic: 'State');
    await service.create(hostId: 'b', title: 'Interview prep');
    final lounges = await service.lounges().first;
    expect(lounges.length, 2);
    expect(
      lounges.map((l) => l.title),
      containsAll(['Flutter talk', 'Interview prep']),
    );
    expect(lounges.firstWhere((l) => l.hostId == 'a').topic, 'State');
    await service.close(lounges.first.id);
    expect((await service.lounges().first).length, 1);
  });

  test('a lounge needs a title', () {
    expect(
      LoungeService(FakeFirebaseFirestore()).create(hostId: 'a', title: ' '),
      throwsArgumentError,
    );
  });
}
