import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:it_hub/features/connections/connection_service.dart';
import 'package:it_hub/features/profile/skills.dart';

void main() {
  test('skills are trimmed, unique and limited', () {
    expect(parseSkills('Flutter, dart ,, FLUTTER\nGo'), [
      'Flutter',
      'dart',
      'Go',
    ]);
    expect(parseSkills(''), isEmpty);
    expect(parseSkills('a' * 40).single.length, kMaxSkillLength);
    expect(
      parseSkills(List.generate(20, (i) => 's$i').join(',')).length,
      kMaxSkills,
    );
  });

  test('following, counting and unfollowing', () async {
    final service = ConnectionService(FakeFirebaseFirestore());
    await service.follow('a', 'b');
    await service.follow('c', 'b');
    await service.follow('a', 'a'); // yourself: ignored
    expect(await service.isFollowing('a', 'b').first, isTrue);
    expect(await service.isFollowing('b', 'a').first, isFalse);
    expect(await service.followers('b'), 2);
    expect(await service.following('a'), 1);
    await service.unfollow('a', 'b');
    expect(await service.followers('b'), 1);
  });
}
