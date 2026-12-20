import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:it_hub/core/media/attachment.dart';
import 'package:it_hub/core/media/attachment_view.dart';
import 'package:it_hub/core/theme.dart';
import 'package:it_hub/core/ui/messages.dart';
import 'package:it_hub/core/ui/type.dart';
import 'package:it_hub/features/auth/models/user_model.dart';
import 'package:it_hub/features/chat/create_group_screen.dart';
import 'package:it_hub/features/chat/models/chat_model.dart';
import 'package:it_hub/features/home/chat_list_screen.dart';
import 'package:it_hub/features/search/presentation/user_search_screen.dart';

ChatPreview chat(
  String name, {
  int unread = 0,
  bool group = false,
  String last = '',
}) => ChatPreview(
  id: name,
  name: name,
  username: name.toLowerCase(),
  lastMessage: last,
  lastMessageTime: DateTime(2026),
  avatarUrl: '',
  otherUserId: group ? '' : 'u-$name',
  unreadCount: unread,
  isGroup: group,
);

void main() {
  setUpAll(() => AppType.useWebFonts = false);

  final chats = [
    chat('Aigerim', unread: 2, last: 'send me the PR'),
    chat('Core team', group: true, last: 'deploy is green'),
    chat('Timur', last: 'Voice message'),
  ];

  test('chat filters and search combine', () {
    List<String> names(ChatFilter f, [String q = '']) => [
      for (final c in filterChats(chats, f, q)) c.name,
    ];
    expect(names(ChatFilter.all), ['Aigerim', 'Core team', 'Timur']);
    expect(names(ChatFilter.unread), ['Aigerim']);
    expect(names(ChatFilter.groups), ['Core team']);
    expect(names(ChatFilter.all, 'DEPLOY'), ['Core team']);
    expect(names(ChatFilter.groups, 'timur'), isEmpty);
  });

  test('the new chat button says what will happen', () {
    ({String label, bool enabled}) f(int n, {bool add = false}) =>
        selectionAction(selected: n, addingToGroup: add);
    expect(f(0).enabled, isFalse);
    expect(f(1), (label: 'Open chat', enabled: true));
    expect(f(3), (label: 'Next: create group (3)', enabled: true));
    expect(f(2, add: true).label, 'Add 2 members');
    expect(f(1, add: true).label, 'Add 1 member');
    expect(f(0, add: true).enabled, isFalse);
  });

  test('days are named the way people say them', () {
    final now = DateTime(2026, 12, 21, 10);
    expect(dayLabel(DateTime(2026, 12, 21, 1), now), 'Today');
    expect(dayLabel(DateTime(2026, 12, 20, 23), now), 'Yesterday');
    expect(dayLabel(DateTime(2026, 12, 18), now), 'Fri, Dec 18');
    expect(dayLabel(DateTime(2025, 1, 2), now), 'Thu, Jan 2, 2025');
    expect(clockTime(DateTime(2026, 1, 1, 9, 5)), '09:05');
    expect(sameDay(DateTime(2026, 5, 1, 0), DateTime(2026, 5, 1, 23)), isTrue);
  });

  test('a voice waveform is stable and a file shows its type', () {
    expect(waveform('a'), waveform('a'));
    expect(waveform('a'), isNot(waveform('b')));
    expect(waveform('a').every((v) => v >= 0.25 && v <= 1), isTrue);
    expect(fileKind('outbox-design-v2.pdf'), 'PDF');
    expect(fileKind('archive.tar.gz'), 'GZ');
    expect(fileKind('README'), 'FILE');
  });

  Widget app(Widget child) => MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(body: child),
  );

  testWidgets('every kind of message fits a 360px phone at 1.3x text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    const longName =
        'A very long file name for the design review of the outbox.pdf';
    await tester.pumpWidget(
      app(
        ListView(
          children: [
            const DateChip('Today'),
            const MessageBubble(
              mine: false,
              sender: 'Timur Bekov-Zhaksylykov',
              time: '10:42',
              text:
                  'How are you handling retries when the socket drops mid-send? '
                  'A very long message with an unbreakable_identifier_that_is_long',
              reactions: '+1 · 6',
            ),
            const MessageBubble(
              mine: true,
              text:
                  'Here:\n```\nfinal delay = min(30, pow(2, n)) + random();\n```',
              time: '10:48',
              read: true,
            ),
            const MessageBubble(
              mine: false,
              quote: (
                author: 'You',
                text: 'Is 19:00 ok? Is 19:00 ok? Is 19:00 ok?',
              ),
              text: 'Perfect.',
            ),
            const MessageBubble(
              mine: true,
              bare: true,
              attachment: AttachmentView(
                mine: true,
                attachment: Attachment(
                  type: 'file',
                  url: 'https://x/a.pdf',
                  fileName: longName,
                ),
              ),
              time: '10:50',
            ),
            const MessageBubble(
              mine: false,
              attachment: AttachmentView(
                attachment: Attachment(
                  type: 'audio',
                  url: 'https://x/a.wav',
                  fileName: 'v.wav',
                  durationMs: 21000,
                ),
              ),
            ),
            const MessageBubble(
              mine: true,
              attachment: AttachmentView(
                mine: true,
                attachment: Attachment(
                  type: 'audio',
                  url: 'https://x/b.wav',
                  fileName: 'v.wav',
                  durationMs: 42000,
                ),
              ),
            ),
            const SystemNote('Daniyar was added to the group'),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  final people = {
    for (final n in ['Aigerim Sadykova-Bekova', 'Timur', 'Madina'])
      n: UserModel(
        id: n,
        email: '',
        name: n,
        username: n.toLowerCase(),
        bio: '',
      ),
  };

  for (final width in [360.0, 390.0, 768.0, 1440.0]) {
    testWidgets('new group fits ${width.toInt()}px at 1.3x text', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: CreateGroupScreen(selectedUsers: people),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('MEMBERS · 4'), findsOneWidget);

      // Leaving the name empty is reported without touching the database.
      await tester.tap(find.text('Create group'));
      await tester.pump();
      expect(find.text('Please enter a group name'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const UserSearchScreen()),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Select people'), findsOneWidget);
    });
  }
}
