import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:it_hub/features/chat/receipts.dart';

void main() {
  final t = DateTime(2026, 12, 21, 12);

  test('a message is read once the other person opened the chat after it', () {
    expect(readBy(t, null), isFalse);
    expect(readBy(t, t.subtract(const Duration(seconds: 1))), isFalse);
    expect(readBy(t, t), isTrue);
    expect(readBy(t, t.add(const Duration(minutes: 5))), isTrue);
  });

  test('typing lapses after a few seconds', () {
    expect(isTyping(null, t), isFalse);
    expect(isTyping(t, t.add(const Duration(seconds: 2))), isTrue);
    expect(isTyping(t, t.add(typingWindow)), isFalse);
  });

  test('times are read from a map field and junk is ignored', () {
    final times = timesOf({'a': Timestamp.fromDate(t), 'b': 5, 'c': null});
    expect(times, {'a': t});
    expect(timesOf(null), isEmpty);
  });
}
