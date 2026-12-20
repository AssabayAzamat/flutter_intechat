import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../media/attachment.dart';
import '../media/pickers.dart';
import '../media/voice_recorder.dart';
import '../ui/tokens.dart';

/// Input row shared by direct chats, groups and channels.
class MessageComposer extends StatefulWidget {
  final String hint;
  final Future<void> Function(String text) onSendText;

  /// Called as the user types, for "is typing".
  final VoidCallback? onTyping;
  final Future<void> Function(PickedAttachment file)? onSendAttachment;

  /// No attachments and no voice: replies in a thread are text.
  final bool textOnly;

  const MessageComposer({
    super.key,
    required this.hint,
    required this.onSendText,
    this.onTyping,
    this.onSendAttachment,
    this.textOnly = false,
  });

  @override
  State<MessageComposer> createState() => _MessageComposerState();
}

class _MessageComposerState extends State<MessageComposer> {
  static const _maxRecording = Duration(minutes: 3);

  final _controller = TextEditingController();
  VoiceRecorder? _recorder;
  Timer? _timer;
  Duration _recorded = Duration.zero;
  bool _recording = false;
  bool _uploading = false;

  @override
  void dispose() {
    _timer?.cancel();
    _recorder?.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Could not send: $error')));
  }

  Future<void> _sendText() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    try {
      await widget.onSendText(text);
    } catch (e) {
      // Give the text back so it is not lost.
      if (mounted && _controller.text.isEmpty) _controller.text = text;
      _showError(e);
    }
  }

  Future<void> _send(Future<PickedAttachment?> Function() source) async {
    try {
      final file = await source();
      if (file == null || !mounted) return;
      setState(() => _uploading = true);
      await widget.onSendAttachment?.call(file);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _startRecording() async {
    try {
      final recorder = _recorder ??= VoiceRecorder();
      await recorder.start();
      if (!mounted) return;
      setState(() {
        _recording = true;
        _recorded = Duration.zero;
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        setState(() => _recorded += const Duration(seconds: 1));
        if (_recorded >= _maxRecording) _finishRecording();
      });
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _finishRecording({bool cancel = false}) async {
    _timer?.cancel();
    setState(() => _recording = false);
    if (cancel) {
      await _recorder!.cancel();
    } else {
      await _send(_recorder!.stop);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.divider)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_uploading)
              const LinearProgressIndicator(semanticsLabel: 'Uploading'),
            Padding(
              padding: const EdgeInsets.all(12),
              child: _recording ? _recordingRow(c) : _inputRow(c),
            ),
          ],
        ),
      ),
    );
  }

  Widget _round({
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    required Color background,
    required Color foreground,
  }) => IconButton(
    tooltip: label,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: background,
      foregroundColor: foreground,
      disabledBackgroundColor: background.withValues(alpha: 0.5),
      fixedSize: const Size.square(AppSize.touch),
    ),
    icon: Icon(icon, size: 21),
  );

  Widget _recordingRow(AppColors c) => Row(
    children: [
      _round(
        icon: LucideIcons.trash2,
        label: 'Cancel',
        onPressed: () => _finishRecording(cancel: true),
        background: c.bubble,
        foreground: c.dangerText,
      ),
      const SizedBox(width: 12),
      Icon(Icons.fiber_manual_record, color: c.danger, size: 14),
      const SizedBox(width: 8),
      Expanded(child: Text('Recording ${formatDuration(_recorded)}')),
      _round(
        icon: LucideIcons.sendHorizontal,
        label: 'Send voice message',
        onPressed: _finishRecording,
        background: c.primary,
        foreground: AppColors.onFill,
      ),
    ],
  );

  Widget _inputRow(AppColors c) {
    // No outline in any state, whatever the theme says about inputs.
    final pill = OutlineInputBorder(
      borderRadius: BorderRadius.circular(22),
      borderSide: BorderSide.none,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (!widget.textOnly) ...[
          _round(
            icon: LucideIcons.plus,
            label: 'Attach',
            onPressed: _uploading
                ? null
                : () => _send(() => showAttachmentSheet(context)),
            background: c.bubble,
            foreground: c.link,
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: TextField(
            controller: _controller,
            onChanged: (_) => widget.onTyping?.call(),
            minLines: 1,
            maxLines: 5,
            textInputAction: TextInputAction.send,
            style: Theme.of(context).textTheme.bodyLarge,
            decoration: InputDecoration(
              hintText: widget.hint,
              isDense: true,
              filled: true,
              fillColor: c.bubble,
              border: pill,
              enabledBorder: pill,
              focusedBorder: pill,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 11,
              ),
            ),
            onSubmitted: (_) => _sendText(),
          ),
        ),
        const SizedBox(width: 8),
        ValueListenableBuilder(
          valueListenable: _controller,
          builder: (context, value, _) {
            final empty = value.text.trim().isEmpty;
            return _round(
              icon: empty && !widget.textOnly
                  ? LucideIcons.mic
                  : LucideIcons.sendHorizontal,
              label: empty ? 'Record voice message' : 'Send',
              onPressed: empty
                  ? (widget.textOnly || _uploading ? null : _startRecording)
                  : _sendText,
              background: c.primary,
              foreground: AppColors.onFill,
            );
          },
        ),
      ],
    );
  }
}
