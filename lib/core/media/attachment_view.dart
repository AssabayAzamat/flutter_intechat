import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'attachment.dart';

/// Renders an attachment inside a message bubble.
class AttachmentView extends StatelessWidget {
  final Attachment attachment;

  const AttachmentView({super.key, required this.attachment});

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
    if (attachment.type == 'audio') {
      return _VoicePlayer(attachment: attachment);
    }
    if (attachment.type == 'image') {
      final image = Image.network(
        attachment.url,
        fit: BoxFit.cover,
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        errorBuilder: (_, _, _) => const Icon(Icons.broken_image, size: 48),
      );
      return GestureDetector(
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
          constraints: const BoxConstraints(maxHeight: 250, maxWidth: 280),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: image,
          ),
        ),
      );
    }
    return InkWell(
      onTap: () => _open(context),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            attachment.type == 'video'
                ? Icons.play_circle_fill
                : Icons.insert_drive_file,
            size: 32,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              attachment.fileName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _VoicePlayer extends StatefulWidget {
  final Attachment attachment;

  const _VoicePlayer({required this.attachment});

  @override
  State<_VoicePlayer> createState() => _VoicePlayerState();
}

class _VoicePlayerState extends State<_VoicePlayer> {
  // Created on first play, so a long history does not open a player per bubble.
  AudioPlayer? _player;
  final List<StreamSubscription<Object?>> _subscriptions = [];
  Duration _position = Duration.zero;
  bool _playing = false;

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
    final total = Duration(milliseconds: widget.attachment.durationMs ?? 0);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: _toggle,
          icon: Icon(_playing ? Icons.pause_circle : Icons.play_circle),
          iconSize: 32,
        ),
        SizedBox(
          width: 100,
          child: LinearProgressIndicator(
            value: total.inMilliseconds == 0
                ? 0
                : (_position.inMilliseconds / total.inMilliseconds).clamp(0, 1),
          ),
        ),
        const SizedBox(width: 8),
        Text(formatDuration(_playing ? _position : total)),
      ],
    );
  }
}
