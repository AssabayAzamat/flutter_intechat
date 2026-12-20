import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:it_hub/core/theme.dart';
import 'package:it_hub/core/ui/app_shell.dart';
import 'package:it_hub/core/ui/type.dart';
import 'package:it_hub/core/users/user_cache.dart';
import 'package:it_hub/features/ai_advisor/data/recommendation.dart';
import 'package:it_hub/features/channels/models/channel_model.dart';
import 'package:it_hub/features/conference/models/conference_model.dart';
import 'package:it_hub/features/auth/models/user_model.dart';
import 'package:it_hub/features/home/desktop_sidebar.dart';
import 'package:it_hub/features/home/home_view.dart';

const user = (id: 'me', name: 'Azamat Assabay With A Long Name', photoUrl: '');

CommunityConference event(String id, Duration from) => CommunityConference(
  id: id,
  title: 'Kubernetes office hours: bring your broken cluster $id',
  hostName: 'Daniyar Kairatuly',
  hostId: 'h',
  platform: 'Microsoft Teams',
  meetingLink: 'https://example.com',
  language: 'English',
  startTime: DateTime.now().add(from),
  timeZone: 'UTC',
  interestedUserIds: const ['me'],
  category: 'DevOps',
  description: '',
);

final channel = Channel.fromMap({
  'name': 'a-very-long-channel-name-for-devops-and-cloud',
  'lastMessageText': 'A long last message that has to be cut off somewhere',
}, 'c');

void nothing() {}

Widget app(int Function() selected, ValueChanged<AppDestination> onSelect) =>
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: Builder(
        builder: (context) {
          final desktop =
              ShellLayout.of(MediaQuery.sizeOf(context).width) ==
              ShellLayout.desktop;
          return AppShell(
            current: AppDestination.values[selected()],
            onSelect: onSelect,
            user: user,
            unreadChats: 15,
            sidebar: DesktopSidebar(
              current: AppDestination.home,
              onSelect: onSelect,
              channels: [channel],
              isUnread: (_) => true,
              onChannel: (_) {},
              unreadChats: 15,
              liveEvents: 1,
              user: user,
              onAdvisor: nothing,
            ),
            body: HomeView(
              desktop: desktop,
              data: HomeData(
                userId: 'me',
                suggestion: recommend(['DevOps']),
                isUnread: (_) => true,
                live: [event('1', const Duration(minutes: -5))],
                upcoming: [event('2', const Duration(days: 2))],
                channels: [channel],
                people: [
                  UserModel(
                    id: 'p',
                    email: '',
                    name: 'Madina Rakhimova-Zhaksylykova',
                    username: 'madina_rakhimova',
                    bio: '',
                  ),
                ],
                hasNews: true,
              ),
              actions: HomeActions(
                search: nothing,
                notifications: nothing,
                newChat: nothing,
                hostEvent: nothing,
                events: nothing,
                schedule: nothing,
                channels: nothing,
                seePath: nothing,
                askAi: nothing,
                openChannel: (_) {},
                openEvent: (_) {},
                join: (_) {},
                toggleStar: (_) {},
                message: (_) {},
              ),
            ),
          );
        },
      ),
    );

void main() {
  setUpAll(() {
    AppType.useWebFonts = false;
    UserCache.instance = UserCache(FakeFirebaseFirestore());
  });

  // Phone, tablet and desktop widths of the spec, with large text.
  for (final width in [360.0, 390.0, 768.0, 1024.0, 1200.0, 1440.0]) {
    testWidgets('shell and home fit ${width.toInt()}px', (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(app(() => 0, (_) {}));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);

      final layout = ShellLayout.of(width);
      expect(
        find.byType(NavigationBar),
        layout == ShellLayout.phone ? findsOneWidget : findsNothing,
      );
      expect(
        find.byType(NavigationRail),
        layout == ShellLayout.tablet ? findsOneWidget : findsNothing,
      );
      expect(
        find.byType(DesktopSidebar),
        layout == ShellLayout.desktop ? findsOneWidget : findsNothing,
      );

      // To the end of the page, so every card is laid out.
      for (var i = 0; i < 8; i++) {
        await tester.drag(find.byType(ListView).last, const Offset(0, -500));
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('the bottom bar switches destinations', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    AppDestination? picked;

    await tester.pumpWidget(app(() => 0, (value) => picked = value));
    await tester.tap(find.text('Events'));
    expect(picked, AppDestination.events);
  });
}
