/// 0 (empty) to 4 (strong). Length, mixed case, a digit and a symbol each
/// count once; a password under 8 characters never scores above 1.
int passwordStrength(String password) {
  if (password.isEmpty) return 0;
  var score = 0;
  if (password.length >= 8) score++;
  if (RegExp('[a-z]').hasMatch(password) &&
      RegExp('[A-Z]').hasMatch(password)) {
    score++;
  }
  if (RegExp('[0-9]').hasMatch(password)) score++;
  if (RegExp(r'[^A-Za-z0-9]').hasMatch(password)) score++;
  if (password.length < 8) return score.clamp(1, 1);
  return score.clamp(1, 4);
}

String passwordStrengthLabel(int score) =>
    const ['', 'Weak', 'Okay', 'Good', 'Strong'][score.clamp(0, 4)];

/// A readable message for a sign-in or sign-up failure.
String authMessage(Object error) {
  final text = error.toString();
  final code = RegExp(r'\[firebase_auth/([\w-]+)\]').firstMatch(text)?.group(1);
  return switch (code) {
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => 'Wrong email or password',
    'invalid-email' => 'Please enter a valid email',
    'email-already-in-use' => 'An account with this email already exists',
    'weak-password' => 'Choose a stronger password',
    'too-many-requests' => 'Too many attempts. Try again in a few minutes',
    'network-request-failed' => 'No connection. Check your network',
    'user-disabled' => 'This account is disabled',
    'operation-not-allowed' => 'This sign-in method is not enabled',
    _ => text.replaceFirst(RegExp(r'^Exception: '), ''),
  };
}

/// What a new password has to satisfy, and what it does not yet.
({bool length, bool varied, bool different, bool matches, bool filled})
passwordRules({
  required String current,
  required String next,
  required String confirm,
}) => (
  length: next.length >= 8,
  varied:
      RegExp(r'[0-9]').hasMatch(next) || RegExp(r'[^A-Za-z0-9]').hasMatch(next),
  different: next.isNotEmpty && next != current,
  matches: confirm.isNotEmpty && confirm == next,
  filled: current.isNotEmpty,
);

/// The new password can be sent.
bool passwordAcceptable(
  ({bool length, bool varied, bool different, bool matches, bool filled}) r,
) => r.length && r.varied && r.different && r.matches && r.filled;
