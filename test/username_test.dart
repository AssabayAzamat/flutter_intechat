import 'package:flutter_test/flutter_test.dart';
import 'package:it_hub/features/auth/username.dart';

void main() {
  test('normalizes case, spaces and a leading @', () {
    expect(normalizeUsername('  @John_Doe '), 'john_doe');
  });

  test('rejects names the database rules would refuse', () {
    for (final bad in ['', 'ab', 'a/b', 'has space', 'a' * 21]) {
      expect(validateUsername(bad), isNotNull, reason: bad);
    }
    expect(validateUsername('John_Doe'), isNull);
  });

  test('builds a valid name from an e-mail prefix', () {
    for (final raw in ['john.doe+x', 'ab', 'a' * 40, 'Әсем']) {
      expect(validateUsername(usernameFrom(raw)), isNull, reason: raw);
      expect(
        validateUsername(usernameFrom(raw, suffix: '_abc123')),
        isNull,
        reason: raw,
      );
    }
  });
}
