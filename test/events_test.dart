import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:it_hub/core/theme.dart';
import 'package:it_hub/core/ui/chips.dart';
import 'package:it_hub/core/ui/events.dart';
import 'package:it_hub/core/ui/lists.dart';
import 'package:it_hub/core/ui/type.dart';
import 'package:it_hub/features/channels/models/channel_model.dart';
import 'package:it_hub/features/channels/presentation/channel_discovery_screen.dart';
import 'package:it_hub/features/conference/event_logic.dart';
import 'package:it_hub/features/conference/models/conference_model.dart';
import 'package:it_hub/features/conference/presentation/conference_list_screen.dart';
import 'package:it_hub/features/conference/presentation/create_conference_screen.dart';
import 'package:it_hub/features/events/my_schedule_screen.dart';

final now = DateTime(2026, 12, 21, 12);

CommunityConference event(
  String id,
  Duration from, {
  String category = 'AI',
  List<String> going = const [],
}) => CommunityConference(
  id: id,
  title: 'Event $id',
  hostName: 'Host',
  hostId: 'h',
  platform: 'Zoom',
  meetingLink: 'https://zoom.us/j/1?a=b&c=d',
  language: 'English',
  startTime: now.add(from),
  timeZone: 'UTC',
  interestedUserIds: going,
  category: category,
  description: 'Bring questions & code',
);

Channel channel(String name, String category, List<String> members) =>
    Channel.fromMap({
      'name': name,
      'category': category,
      'description': 'About $name',
      'memberIds': members,
    }, name);

void main() {
  setUpAll(() => AppType.useWebFonts = false);

  test('an event is upcoming, live for two hours, then past', () {
    final e = event('1', Duration.zero);
    expect(
      phaseOf(e, now.subtract(const Duration(minutes: 1))),
      EventPhase.upcoming,
    );
    expect(phaseOf(e, now), EventPhase.live);
    expect(
      phaseOf(e, now.add(const Duration(hours: 1, minutes: 59))),
      EventPhase.live,
    );
    expect(phaseOf(e, now.add(const Duration(hours: 2))), EventPhase.past);
  });

  test('start times read like speech', () {
    String r(Duration d) => relativeStart(now.add(d), now);
    expect(r(const Duration(seconds: 20)), 'starting now');
    expect(r(const Duration(minutes: 12)), 'in 12 min');
    expect(r(const Duration(hours: 1)), 'in 1 hour');
    expect(r(const Duration(hours: 5)), 'in 5 hours');
    expect(r(const Duration(days: 2)), 'in 2 days');
    expect(r(const Duration(minutes: -18)), 'started 18 min ago');
    expect(r(const Duration(days: -3)), '3 days ago');
  });

  test('the calendar link carries the event and survives odd characters', () {
    final url = calendarUrl(event('1', const Duration(days: 1)));
    expect(url.host, 'www.google.com');
    expect(url.queryParameters['text'], 'Event 1');
    expect(url.queryParameters['details'], 'Bring questions & code');
    expect(url.queryParameters['location'], 'https://zoom.us/j/1?a=b&c=d');
    final dates = url.queryParameters['dates']!.split('/');
    expect(dates, hasLength(2));
    expect(RegExp(r'^\d{8}T\d{6}Z$').hasMatch(dates[0]), isTrue);
    expect(dates[0].compareTo(dates[1]), lessThan(0));
  });

  test('a week starts today and has seven days', () {
    final week = weekFrom(now);
    expect(week, hasLength(7));
    expect(week.first, DateTime(2026, 12, 21));
    expect(week.last, DateTime(2026, 12, 27));
  });

  test('tabs list their own events, nearest first and recent past first', () {
    final all = [
      event('later', const Duration(days: 5)),
      event('soon', const Duration(days: 1), category: 'Web'),
      event('live', const Duration(minutes: -30)),
      event('old', const Duration(days: -3)),
      event('older', const Duration(days: -9)),
    ];
    List<String> ids(EventPhase p, [String c = 'All']) => [
      for (final e in eventsFor(all, p, c, now)) e.id,
    ];
    expect(ids(EventPhase.upcoming), ['soon', 'later']);
    expect(ids(EventPhase.upcoming, 'Web'), ['soon']);
    expect(ids(EventPhase.live), ['live']);
    expect(ids(EventPhase.past), ['old', 'older']);
  });

  test('the schedule picks the events of one day', () {
    final events = [
      event('a', const Duration(hours: 3)),
      event('b', const Duration(hours: 20)),
    ];
    expect([for (final e in onDay(events, now)) e.id], ['a']);
  });

  test('channels filter by tab, category and search', () {
    final all = [
      channel('flutter', 'Development', ['me']),
      channel('devops-cloud', 'Infrastructure', []),
      channel('tech-news', 'Community', ['me']),
    ];
    List<String> names(ChannelView v, {String? c, String q = ''}) => [
      for (final ch in channelsFor(
        all,
        userId: 'me',
        view: v,
        category: c,
        query: q,
      ))
        ch.name,
    ];
    expect(names(ChannelView.all), ['devops-cloud', 'flutter', 'tech-news']);
    expect(names(ChannelView.joined), ['flutter', 'tech-news']);
    expect(names(ChannelView.all, c: 'Infrastructure'), ['devops-cloud']);
    expect(names(ChannelView.joined, q: 'NEWS'), ['tech-news']);
  });

  Widget app(Widget child) => MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(body: child),
  );

  testWidgets('cards fit 360px at 1.3x text, live and long titles too', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      app(
        ListView(
          padding: const EdgeInsets.all(16),
          children: [
            EventCard(
              title:
                  'Kubernetes office hours: bring your broken cluster and '
                  'your questions about everything',
              category: 'DevOps',
              categoryColor: Colors.orange,
              platform: 'Microsoft Teams',
              startTime: now,
              meta: eventMeta(event('1', Duration.zero)),
              live: true,
              starred: true,
              onStar: () {},
            ),
            ChannelTile(
              name: 'a-very-long-channel-name-for-devops-and-cloud',
              description:
                  'A long description that has to be cut off somewhere',
              members: 1200,
              online: 32,
              joined: true,
              onToggle: () {},
            ),
            SegmentedTabs<int>(
              options: const [(0, 'Upcoming'), (1, 'Live · 12'), (2, 'Past')],
              selected: 1,
              onChanged: (_) {},
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  for (final width in [360.0, 390.0, 768.0, 1440.0]) {
    testWidgets('host an event fits ${width.toInt()}px at 1.3x text', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      for (final screen in [
        const CreateConferenceScreen(),
        CreateConferenceScreen(
          conference: event('1', const Duration(days: 2), category: 'Web'),
        ),
      ]) {
        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.darkTheme, home: screen),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        await tester.drag(find.byType(ListView).first, const Offset(0, -1500));
        await tester.pump();
        expect(tester.takeException(), isNull);
      }

      // Empty fields are reported before anything is sent.
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const CreateConferenceScreen(),
        ),
      );
      await tester.tap(find.text('Publish event'));
      await tester.pump();
      expect(find.text('Title is required'), findsOneWidget);
      expect(find.text('Description is required'), findsOneWidget);
      expect(find.text('Link is required'), findsOneWidget);
    });
  }

  testWidgets('an event being edited opens with its own platform chosen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: CreateConferenceScreen(
          conference: event('1', const Duration(days: 1)),
        ),
      ),
    );
    expect(find.text('Update event'), findsOneWidget);
    expect(find.text('Zoom'), findsOneWidget);
  });

  test('an event with its own end time is live and past by that time', () {
    final base = event('x', const Duration(hours: -1));
    final short = CommunityConference(
      id: base.id,
      title: base.title,
      hostName: base.hostName,
      hostId: base.hostId,
      platform: base.platform,
      meetingLink: base.meetingLink,
      language: base.language,
      startTime: base.startTime,
      endTime: base.startTime.add(const Duration(minutes: 30)),
      timeZone: base.timeZone,
      interestedUserIds: base.interestedUserIds,
      category: base.category,
      description: base.description,
    );
    expect(phaseOf(base, now), EventPhase.live, reason: 'default 2 h');
    expect(phaseOf(short, now), EventPhase.past);
    expect(calendarUrl(short).queryParameters['dates'], contains('/'));
    expect(short.toMap()['endTime'], isNotNull);
    expect(base.toMap().containsKey('endTime'), isFalse);
    expect(lengthLabel(const Duration(minutes: 90)), '1.5 h');
    expect(lengthLabel(const Duration(hours: 2)), '2 h');
  });
}
