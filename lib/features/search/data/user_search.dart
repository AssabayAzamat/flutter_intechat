import 'package:cloud_firestore/cloud_firestore.dart';

import '../../auth/models/user_model.dart';
import '../../auth/username.dart';

/// True when any of [fields] contains [query], ignoring case.
bool matchesQuery(String query, Iterable<String> fields) {
  final needle = query.trim().toLowerCase();
  return fields.any((field) => field.toLowerCase().contains(needle));
}

/// Prefix search over usernames and display names.
Future<List<UserModel>> searchUsers(String query) async {
  final needle = normalizeUsername(query);
  if (needle.isEmpty) return [];
  final users = FirebaseFirestore.instance.collection('users');
  // Older profiles have only `name`, usually capitalized.
  final capitalized = needle[0].toUpperCase() + needle.substring(1);
  final snapshots = await Future.wait([
    for (final (field, prefix) in [
      ('username', needle),
      ('nameLower', needle),
      ('name', capitalized),
    ])
      users
          .orderBy(field)
          .startAt([prefix])
          .endAt(['$prefix\uf8ff'])
          .limit(20)
          .get(),
  ]);
  final found = <String, UserModel>{
    for (final snapshot in snapshots)
      for (final doc in snapshot.docs)
        doc.id: UserModel.fromMap(doc.data(), doc.id),
  };
  return found.values.toList();
}
