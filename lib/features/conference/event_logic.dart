import 'package:intl/intl.dart';

import 'models/conference_model.dart';

enum EventPhase { upcoming, live, past }

/// Lengths offered when hosting; two hours is the default.
const eventLengths = [
  Duration(minutes: 30),
  Duration(hours: 1),
  Duration(minutes: 90),
  Duration(hours: 2),
  Duration(hours: 3),
];
const eventLength = Duration(hours: 2);

/// "30 min", "1 h", "1.5 h".
String lengthLabel(Duration d) => d.inMinutes < 60
    ? '${d.inMinutes} min'
    : d.inMinutes % 60 == 0
    ? '${d.inHours} h'
    : '${d.inMinutes / 60} h';

EventPhase phaseOf(CommunityConference event, DateTime now) {
  if (now.isBefore(event.startTime)) return EventPhase.upcoming;
  if (now.isBefore(event.end)) return EventPhase.live;
  return EventPhase.past;
}

/// "in 2 days", "in 3 hours", "in 12 min", "started 18 min ago", "2 days ago".
String relativeStart(DateTime start, DateTime now) {
  final diff = start.difference(now);
  final ahead = !diff.isNegative;
  final span = diff.abs();
  final String amount;
  if (span.inMinutes < 1) {
    return ahead ? 'starting now' : 'just started';
  } else if (span.inMinutes < 60) {
    amount = '${span.inMinutes} min';
  } else if (span.inHours < 24) {
    amount = '${span.inHours} ${span.inHours == 1 ? 'hour' : 'hours'}';
  } else {
    amount = '${span.inDays} ${span.inDays == 1 ? 'day' : 'days'}';
  }
  if (ahead) return 'in $amount';
  return span.inHours < 2 ? 'started $amount ago' : '$amount ago';
}

/// "Wed 19:00".
String weekdayTime(DateTime time) => DateFormat('EEE HH:mm').format(time);

/// "Wed 19:00 · Aigerim S. · 64 going".
String eventMeta(CommunityConference event) =>
    '${weekdayTime(event.startTime)} · ${event.hostName} · '
    '${event.interestedUserIds.length} going';

/// The seven days from [first], midnight to midnight.
List<DateTime> weekFrom(DateTime first) => [
  for (var i = 0; i < 7; i++) DateTime(first.year, first.month, first.day + i),
];

/// Link that adds the event to Google Calendar.
Uri calendarUrl(CommunityConference event) {
  String stamp(DateTime time) =>
      '${time.toUtc().toIso8601String().replaceAll(RegExp(r'[:-]'), '').split('.')[0]}Z';
  final dates = '${stamp(event.startTime)}/${stamp(event.end)}';
  return Uri.https('www.google.com', '/calendar/render', {
    'action': 'TEMPLATE',
    'text': event.title,
    'dates': dates,
    'details': event.description,
    'location': event.meetingLink,
  });
}

/// Where an event takes place; the stored value is the name.
const eventPlatforms = [
  'Google Meet',
  'Zoom',
  'Microsoft Teams',
  'YouTube',
  'Discord',
  'Other',
];
