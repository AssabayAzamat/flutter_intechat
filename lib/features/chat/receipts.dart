import 'package:cloud_firestore/cloud_firestore.dart';

/// How long after the last keystroke someone still counts as typing.
const typingWindow = Duration(seconds: 6);

/// Timestamps stored in a map field (`readAt`, `typing`), by user id.
Map<String, DateTime> timesOf(Object? raw) => {
  if (raw is Map)
    for (final entry in raw.entries)
      if (entry.value is Timestamp)
        entry.key as String: (entry.value as Timestamp).toDate(),
};

/// A message is read once the other person opened the chat after it was sent.
bool readBy(DateTime sent, DateTime? otherReadAt) =>
    otherReadAt != null && !otherReadAt.isBefore(sent);

bool isTyping(DateTime? at, DateTime now) =>
    at != null && now.difference(at) < typingWindow;
