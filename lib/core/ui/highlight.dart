import 'package:flutter/material.dart';

import 'tokens.dart';

/// [text] cut into pieces, marking those that match [query] (ignoring case).
List<({String text, bool match})> splitMatches(String text, String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty || text.isEmpty) return [(text: text, match: false)];
  final lower = text.toLowerCase();
  final pieces = <({String text, bool match})>[];
  var from = 0;
  while (true) {
    final at = lower.indexOf(needle, from);
    if (at < 0) break;
    if (at > from) pieces.add((text: text.substring(from, at), match: false));
    pieces.add((text: text.substring(at, at + needle.length), match: true));
    from = at + needle.length;
  }
  if (from < text.length) {
    pieces.add((text: text.substring(from), match: false));
  }
  return pieces;
}

/// Text with the part that matches a search shown on a soft orange ground.
class HighlightedText extends StatelessWidget {
  final String text;
  final String query;
  final TextStyle? style;
  final int? maxLines;

  const HighlightedText(
    this.text, {
    super.key,
    required this.query,
    this.style,
    this.maxLines,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Text.rich(
      TextSpan(
        children: [
          for (final piece in splitMatches(text, query))
            TextSpan(
              text: piece.text,
              style: piece.match
                  ? TextStyle(backgroundColor: c.liveSoft, color: c.liveText)
                  : null,
            ),
        ],
      ),
      style: style,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
    );
  }
}
