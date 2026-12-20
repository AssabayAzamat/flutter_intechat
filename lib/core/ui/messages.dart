import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'tokens.dart';
import 'type.dart';

/// Splits a message into plain text and ``` fenced code.
List<({bool code, String text})> splitCode(String message) {
  final parts = message.split('```');
  // An unclosed fence is ordinary text.
  if (parts.length.isEven) return [(code: false, text: message)];
  return [
    for (final (i, part) in parts.indexed)
      if (part.trim().isNotEmpty)
        (
          code: i.isOdd,
          // Drop a language name on the line of the opening fence.
          text: i.isOdd
              ? part.replaceFirst(RegExp(r'^[a-zA-Z0-9+#-]*\n'), '').trimRight()
              : part.trim(),
        ),
  ];
}

class CodeBlock extends StatelessWidget {
  final String code;

  const CodeBlock(this.code, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.colors.codeBlock,
        borderRadius: BorderRadius.circular(AppRadius.small + 2),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SelectableText(
          code,
          style: AppType.mono(12.5).copyWith(color: AppColors.onInk),
        ),
      ),
    );
  }
}

/// A message: incoming on the left, outgoing in primary on the right.
/// Attachments, quote and reactions are optional.
class MessageBubble extends StatelessWidget {
  final bool mine;
  final String text;
  final String? sender;
  final String? time;
  final Widget? leading;
  final Widget? attachment;
  final ({String author, String text})? quote;
  final String? reactions;

  /// Null hides the ticks: there is no read data yet.
  final bool? read;

  /// No bubble around the content: a file card or a picture on its own.
  final bool bare;

  const MessageBubble({
    super.key,
    required this.mine,
    this.text = '',
    this.sender,
    this.time,
    this.leading,
    this.attachment,
    this.quote,
    this.reactions,
    this.read,
    this.bare = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final foreground = mine ? AppColors.onFill : c.text;
    final body = AppType.body(15, height: 1.5).copyWith(color: foreground);
    final meta = AppType.body(12).copyWith(color: c.textMuted);
    const big = Radius.circular(18), small = Radius.circular(4);

    final bubble = Container(
      padding: bare
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: bare
          ? null
          : BoxDecoration(
              color: mine ? c.primary : c.bubble,
              borderRadius: BorderRadius.only(
                topLeft: mine ? big : small,
                topRight: mine ? small : big,
                bottomLeft: big,
                bottomRight: big,
              ),
            ),
      child: IntrinsicWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (quote != null)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
                decoration: BoxDecoration(
                  color: c.surface,
                  border: Border(left: BorderSide(color: c.primary, width: 3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      quote!.author,
                      style: AppType.body(
                        12.5,
                        weight: FontWeight.w700,
                      ).copyWith(color: c.link),
                    ),
                    Text(
                      quote!.text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: meta,
                    ),
                  ],
                ),
              ),
            ?attachment == null
                ? null
                : IconTheme.merge(
                    data: IconThemeData(color: foreground),
                    child: DefaultTextStyle.merge(
                      style: body,
                      child: attachment!,
                    ),
                  ),
            for (final part in splitCode(text))
              part.code
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: CodeBlock(part.text),
                    )
                  : Text(part.text, style: body),
          ],
        ),
      ),
    );

    final column = Column(
      crossAxisAlignment: mine
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        if (sender != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text.rich(
              TextSpan(
                text: sender,
                style: AppType.body(13.5, weight: FontWeight.w700),
                children: [
                  if (time != null) TextSpan(text: '  $time', style: meta),
                ],
              ),
            ),
          ),
        bubble,
        if ((sender == null && time != null) || reactions != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (reactions != null)
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: c.primarySoft,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      reactions!,
                      style: AppType.body(
                        12,
                        weight: FontWeight.w700,
                      ).copyWith(color: c.onPrimarySoft),
                    ),
                  ),
                if (sender == null && time != null) Text(time!, style: meta),
                if (read != null) ...[
                  const SizedBox(width: 4),
                  Icon(
                    read! ? LucideIcons.checkCheck : LucideIcons.check,
                    size: 14,
                    color: read! ? c.link : c.textMuted,
                    semanticLabel: read! ? 'Read' : 'Sent',
                  ),
                ],
              ],
            ),
          ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: LayoutBuilder(
        builder: (context, box) => Row(
          mainAxisAlignment: mine
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 8)],
            Flexible(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: (box.maxWidth * 0.82).clamp(0, 520),
                ),
                child: column,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The "Today" pill between days.
class DateChip extends StatelessWidget {
  final String label;

  const DateChip(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        decoration: BoxDecoration(
          color: c.bubble,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text(
          label,
          style: AppType.body(
            12,
            weight: FontWeight.w600,
          ).copyWith(color: c.textMuted),
        ),
      ),
    );
  }
}

String clockTime(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// "Today", "Yesterday", then "Mon, Dec 22".
String dayLabel(DateTime day, DateTime now) {
  if (sameDay(day, now)) return 'Today';
  if (sameDay(day, now.subtract(const Duration(days: 1)))) return 'Yesterday';
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final year = day.year == now.year ? '' : ', ${day.year}';
  return '${days[day.weekday - 1]}, ${months[day.month - 1]} ${day.day}$year';
}

/// A join or leave notice in the middle of a conversation.
class SystemNote extends StatelessWidget {
  final String text;

  const SystemNote(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Center(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppType.body(12.5).copyWith(color: context.colors.textMuted),
      ),
    ),
  );
}
