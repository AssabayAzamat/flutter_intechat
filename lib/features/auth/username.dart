/// Usernames double as document IDs in the `usernames` collection, so the
/// format here must stay in sync with `firestore.rules`.
final RegExp _usernamePattern = RegExp(r'^[a-z0-9_]{3,20}$');

String normalizeUsername(String raw) {
  final value = raw.trim().toLowerCase();
  return value.startsWith('@') ? value.substring(1) : value;
}

/// Returns an error message, or null when the username is acceptable.
String? validateUsername(String? raw) {
  final value = normalizeUsername(raw ?? '');
  if (value.isEmpty) return 'Username is required';
  if (!_usernamePattern.hasMatch(value)) {
    return '3-20 characters: letters, numbers and underscores';
  }
  return null;
}

/// Builds a valid username from free text such as an e-mail prefix.
String usernameFrom(String raw, {String suffix = ''}) {
  var base = raw.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '_');
  final maxBase = 20 - suffix.length;
  if (base.length > maxBase) base = base.substring(0, maxBase);
  return '$base$suffix'.padRight(3, '_');
}
