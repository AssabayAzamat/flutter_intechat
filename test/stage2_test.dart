import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:it_hub/core/media/attachment.dart';
import 'package:it_hub/core/widgets/message_composer.dart';
import 'package:it_hub/features/ai_advisor/data/recommendation.dart';
import 'package:it_hub/features/channels/models/channel_model.dart';
import 'package:it_hub/features/chat/models/chat_model.dart';
import 'package:it_hub/features/presence/presence.dart';
import 'package:it_hub/features/search/data/user_search.dart';

void main() {
  final now = DateTime(2026, 6, 1, 12);

  test('presence ages from online to last seen', () {
    String after(Duration idle) => presenceLabel(now.subtract(idle), now);
    expect(presenceLabel(null, now), 'Offline');
    expect(after(const Duration(seconds: 90)), 'Online');
    expect(after(const Duration(minutes: 5)), 'Last seen 5m ago');
    expect(after(const Duration(hours: 3)), 'Last seen 3h ago');
    expect(after(const Duration(days: 2)), 'Last seen 2d ago');
  });

  test('search ignores case', () {
    expect(matchesQuery(' ali ', ['Alice', 'x']), isTrue);
    expect(matchesQuery('bob', ['Alice']), isFalse);
  });

  test('recommendation follows the most marked category', () {
    final result = recommend(['AI', 'Web', 'AI', 'General']);
    expect(result.category, 'AI');
    expect(result.description, 'You marked 2 AI events.');
    expect(recommend(['General']).category, isNull);
  });

  test('a chat preview carries my unread count only', () {
    final preview = ChatPreview.fromMap(
      {
        'participants': ['me', 'you'],
        'unread': {'me': 3, 'you': 7},
      },
      'me_you',
      'me',
    );
    expect(preview.unreadCount, 3);
  });

  test('a message with an attachment round-trips', () {
    const sent = Attachment(
      type: 'audio',
      url: 'https://x/a.wav',
      fileName: 'a.wav',
      durationMs: 1500,
    );
    final read = ChatMessage.fromMap(sent.toMap(), 'id').attachment!;
    expect([read.type, read.url, read.durationMs], ['audio', sent.url, 1500]);
    expect(messagePreview('', 'audio'), '🎤 Voice message');
    expect(messagePreview('hi', null), 'hi');
  });

  test('a channel is unread only after someone else writes', () {
    final channel = Channel.fromMap({
      'lastMessageSenderId': 'you',
    }, 'c').copyWith(lastMessageTime: now);
    expect(channel.hasUnread('me', null), isTrue);
    expect(channel.hasUnread('me', now.add(const Duration(seconds: 1))), false);
    expect(channel.hasUnread('you', null), isFalse);
  });

  testWidgets('composer swaps the mic for send while typing', (tester) async {
    final sent = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MessageComposer(
            hint: 'Type',
            onSendText: (text) async => sent.add(text),
            onSendAttachment: (_) async {},
          ),
        ),
      ),
    );
    expect(find.byIcon(LucideIcons.mic), findsOneWidget);
    await tester.enterText(find.byType(TextField), ' hello ');
    await tester.pump();
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    expect(sent, ['hello']);
    expect(find.byIcon(LucideIcons.mic), findsOneWidget);
  });
}
