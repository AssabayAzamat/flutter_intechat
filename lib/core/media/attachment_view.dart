import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../ui/tokens.dart';
import '../ui/type.dart';
import 'attachment.dart';

/// Pictures, files and videos have a surface of their own; a voice message
/// lives inside a bubble.
bool hasOwnSurface(Attachment attachment) => attachment.type != 'audio';

/// Heights of a decorative waveform, the same for the same message.
List<double> waveform(String seed, {int bars = 28}) {
  var state = 7;
  for (final unit in seed.codeUnits) {
    state = (state * 31 + unit) & 0x7fffffff;
  }
  return [
    for (var i = 0; i < bars; i++)
      () {
        state = (state * 1103515245 + 12345) & 0x7fffffff;
        return 0.25 + (state % 1000) / 1000 * 0.75;
      }(),
  ];
}

/// "PDF", "ZIP"... from a file name.
String fileKind(String name) {
  final dot = name.lastIndexOf('.');
  if (dot < 0 || dot == name.length - 1) return 'FILE';
  return name
      .substring(dot + 1)
      .toUpperCase()
      .padRight(3)
      .substring(0, 3)
      .trim();
}

/// Renders an attachment inside a conversation.
class AttachmentView extends StatelessWidget {
  final Attachment attachment;

  /// Whether it sits on the sender's own (primary) bubble.
  final bool mine;

  const AttachmentView({
    super.key,
    required this.attachment,
    this.mine = false,
  });

  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final opened = await launchUrl(
      Uri.parse(attachment.url),
      mode: LaunchMode.externalApplication,
    );
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not open the file')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (attachment.type == 'audio') {
      return _VoicePlayer(attachment: attachment, mine: mine);
    }
    if (attachment.type == 'image') {
      final image = Image.network(
        attachment.url,
        fit: BoxFit.cover,
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        errorBuilder: (_, _, _) =>
            Icon(LucideIcons.imageOff, size: 48, color: c.textFaint),
      );
      return Semantics(
        button: true,
        label: 'Open picture',
        child: GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => Scaffold(
                backgroundColor: Colors.black,
                appBar: AppBar(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                ),
                body: Center(child: InteractiveViewer(child: image)),
              ),
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 260, maxWidth: 300),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: image,
            ),
          ),
        ),
      );
    }

    final video = attachment.type == 'video';
    return Semantics(
      button: true,
      label: '${video ? 'Open video' : 'Open file'} ${attachment.fileName}',
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: c.border),
        ),
        child: InkWell(
          onTap: () => _open(context),
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.liveSoft,
                    borderRadius: BorderRadius.circular(AppRadius.button),
                  ),
                  child: video
                      ? Icon(LucideIcons.play, color: c.liveText)
                      : Text(
                          fileKind(attachment.fileName),
                          textScaler: TextScaler.noScaling,
                          style: AppType.body(
                            12,
                            weight: FontWeight.w800,
                          ).copyWith(color: c.liveText),
                        ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    attachment.fileName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.body(
                      14.5,
                      weight: FontWeight.w600,
                    ).copyWith(color: c.text),
                  ),
                ),
                const SizedBox(width: 10),
                Icon(LucideIcons.download, size: 20, color: c.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VoicePlayer extends StatefulWidget {
  final Attachment attachment;
  final bool mine;

  const _VoicePlayer({required this.attachment, required this.mine});

  @override
  State<_VoicePlayer> createState() => _VoicePlayerState();
}

class _VoicePlayerState extends State<_VoicePlayer> {
  // Created on first play, so a long history does not open a player per bubble.
  AudioPlayer? _player;
  final List<StreamSubscription<Object?>> _subscriptions = [];
  Duration _position = Duration.zero;
  bool _playing = false;

  late final _bars = waveform(widget.attachment.url);

  AudioPlayer _createPlayer() {
    final player = AudioPlayer();
    _subscriptions.add(
      player.onPositionChanged.listen((value) {
        if (mounted) setState(() => _position = value);
      }),
    );
    _subscriptions.add(
      player.onPlayerComplete.listen((_) {
        if (mounted) {
          setState(() {
            _playing = false;
            _position = Duration.zero;
          });
        }
      }),
    );
    return player;
  }

  Future<void> _toggle() async {
    final player = _player ??= _createPlayer();
    try {
      if (_playing) {
        await player.pause();
      } else {
        await player.play(UrlSource(widget.attachment.url));
      }
      if (mounted) setState(() => _playing = !_playing);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not play: $e')));
      }
    }
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final total = Duration(milliseconds: widget.attachment.durationMs ?? 0);
    final progress = total.inMilliseconds == 0
        ? 0.0
        : (_position.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);

    // On the sender's primary bubble the controls are white.
    final strong = widget.mine ? AppColors.onFill : c.link;
    final faint = widget.mine
        ? AppColors.onFill.withValues(alpha: 0.4)
        : c.link.withValues(alpha: 0.35);
    final button = widget.mine ? AppColors.onFill : c.primary;
    final onButton = widget.mine ? c.primary : AppColors.onFill;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          label: _playing ? 'Pause voice message' : 'Play voice message',
          child: InkWell(
            onTap: _toggle,
            customBorder: const CircleBorder(),
            child: Container(
              width: AppSize.touch,
              height: AppSize.touch,
              decoration: BoxDecoration(color: button, shape: BoxShape.circle),
              child: Icon(
                _playing ? LucideIcons.pause : LucideIcons.play,
                size: 18,
                color: onButton,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 120,
          height: 28,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (final (i, bar) in _bars.indexed)
                Expanded(
                  child: Center(
                    child: Container(
                      width: 2.5,
                      height: 28 * bar,
                      decoration: BoxDecoration(
                        color: i / _bars.length < progress ? strong : faint,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          formatDuration(_playing ? _position : total),
          style: AppType.body(
            12.5,
          ).copyWith(color: widget.mine ? AppColors.onFill : c.textMuted),
        ),
      ],
    );
  }
}
