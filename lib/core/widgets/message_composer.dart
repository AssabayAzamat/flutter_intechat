import 'dart:async';

import 'package:flutter/material.dart';

import '../media/attachment.dart';
import '../media/pickers.dart';
import '../media/voice_recorder.dart';

/// Input row shared by direct chats, groups and channels.
class MessageComposer extends StatefulWidget {
  final String hint;
  final Future<void> Function(String text) onSendText;
  final Future<void> Function(PickedAttachment file) onSendAttachment;

  const MessageComposer({
    super.key,
    required this.hint,
    required this.onSendText,
    required this.onSendAttachment,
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
      await widget.onSendAttachment(file);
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
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_uploading) const LinearProgressIndicator(),
          Padding(
            padding: const EdgeInsets.all(12),
            child: _recording ? _recordingRow() : _inputRow(colors),
          ),
        ],
      ),
    );
  }

  Widget _recordingRow() => Row(
    children: [
      IconButton(
        tooltip: 'Cancel',
        onPressed: () => _finishRecording(cancel: true),
        icon: const Icon(Icons.delete_outline, color: Colors.red),
      ),
      const Icon(Icons.fiber_manual_record, color: Colors.red, size: 14),
      const SizedBox(width: 8),
      Expanded(child: Text('Recording ${formatDuration(_recorded)}')),
      IconButton.filled(
        tooltip: 'Send voice message',
        onPressed: _finishRecording,
        icon: const Icon(Icons.send_rounded),
      ),
    ],
  );

  Widget _inputRow(ColorScheme colors) => Row(
    children: [
      IconButton(
        tooltip: 'Attach',
        onPressed: _uploading
            ? null
            : () => _send(() => showAttachmentSheet(context)),
        icon: Icon(Icons.add_circle_outline, color: colors.primary),
      ),
      Expanded(
        child: TextField(
          controller: _controller,
          minLines: 1,
          maxLines: 5,
          textInputAction: TextInputAction.send,
          decoration: InputDecoration(
            hintText: widget.hint,
            filled: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: BorderSide.none,
            ),
          ),
          onSubmitted: (_) => _sendText(),
        ),
      ),
      const SizedBox(width: 8),
      ValueListenableBuilder(
        valueListenable: _controller,
        builder: (context, value, _) => value.text.trim().isEmpty
            ? IconButton.filled(
                tooltip: 'Record voice message',
                onPressed: _uploading ? null : _startRecording,
                icon: const Icon(Icons.mic),
              )
            : IconButton.filled(
                tooltip: 'Send',
                onPressed: _sendText,
                icon: const Icon(Icons.send_rounded),
              ),
      ),
    ],
  );
}
