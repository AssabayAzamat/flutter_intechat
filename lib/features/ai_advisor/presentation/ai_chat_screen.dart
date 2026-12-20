import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/ui/buttons.dart';
import '../../../core/ui/messages.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/type.dart';
import '../data/ai_service.dart';

const _suggestions = [
  'What should I learn after Flutter basics?',
  'How do I prepare for a system design interview?',
  'Explain Kubernetes to a mobile developer',
];

/// "`code`" in an answer as mono, the rest as written.
List<InlineSpan> inlineCode(String text, TextStyle body, TextStyle code) {
  final parts = text.split('`');
  // An unmatched backtick is just a character.
  if (parts.length.isEven) return [TextSpan(text: text, style: body)];
  return [
    for (final (i, part) in parts.indexed)
      if (part.isNotEmpty) TextSpan(text: part, style: i.isOdd ? code : body),
  ];
}

/// The AI advisor: a conversation with a model that knows IT careers.
class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _aiService = AiService();

  /// {sender: 'user' | 'ai' | 'error', text: ...}
  final List<Map<String, String>> _messages = [];
  bool _loading = false;

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _ask(String text) async {
    final question = text.trim();
    if (question.isEmpty || _loading) return;
    _controller.clear();
    setState(() {
      _messages.add({'sender': 'user', 'text': question});
      _loading = true;
    });
    await _answer();
  }

  Future<void> _answer() async {
    try {
      final reply = await _aiService.send([
        for (final message in _messages)
          if (message['sender'] != 'error') message,
      ]);
      if (mounted) {
        setState(() => _messages.add({'sender': 'ai', 'text': reply}));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _messages.add({'sender': 'error', 'text': '$e'}));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _regenerate() async {
    // Drop the last answer (or error) and ask again.
    setState(() {
      while (_messages.isNotEmpty && _messages.last['sender'] != 'user') {
        _messages.removeLast();
      }
      _loading = _messages.isNotEmpty;
    });
    if (_messages.isNotEmpty) await _answer();
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Copied')));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: c.highlightRow,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(LucideIcons.chevronLeft),
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: c.primary,
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                LucideIcons.sparkles,
                size: 20,
                color: AppColors.onFill,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('AI Tech Advisor', style: text.titleMedium),
                  Text('Powered by Claude', style: text.bodySmall),
                ],
              ),
            ),
          ],
        ),
        actions: [
          AppIconButton(
            icon: LucideIcons.squarePen,
            label: 'New chat',
            onPressed: _messages.isEmpty
                ? null
                : () => setState(_messages.clear),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              Expanded(
                child: _messages.isEmpty ? _welcome(context) : _conversation(),
              ),
              if (_loading) const LinearProgressIndicator(minHeight: 2),
              _composer(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _welcome(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 32),
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: c.primarySoft,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(LucideIcons.sparkles, size: 32, color: c.link),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Hello, need tech help?',
          textAlign: TextAlign.center,
          style: text.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          'Ask me anything about tech, coding or IT careers.',
          textAlign: TextAlign.center,
          style: text.bodyMedium?.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: 24),
        for (final suggestion in _suggestions)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: OutlinedButton(
              onPressed: () => _ask(suggestion),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: c.primarySoftBorder),
                backgroundColor: c.surface,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.all(16),
                minimumSize: const Size.fromHeight(AppSize.touch),
              ),
              child: Text(suggestion, style: text.bodyMedium),
            ),
          ),
      ],
    );
  }

  Widget _conversation() {
    return ListView.builder(
      controller: _scroll,
      reverse: true,
      padding: const EdgeInsets.all(16),
      itemCount: _messages.length,
      itemBuilder: (context, i) {
        final index = _messages.length - 1 - i;
        final message = _messages[index];
        final last = index == _messages.length - 1;
        return switch (message['sender']) {
          'user' => MessageBubble(mine: true, text: message['text']!),
          'error' => _error(message['text']!),
          _ => _answerCard(message['text']!, last && !_loading),
        };
      },
    );
  }

  Widget _error(String message) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.liveSoft,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                message.replaceFirst('Exception: ', ''),
                style: AppType.body(14).copyWith(color: c.dangerText),
              ),
            ),
            TextButton(onPressed: _regenerate, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }

  Widget _answerCard(String answer, bool actions) {
    final c = context.colors;
    final body = AppType.body(15, height: 1.55).copyWith(color: c.text);
    final code = AppType.mono(
      13.5,
    ).copyWith(backgroundColor: c.bubble, color: c.text);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: c.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: c.primary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        LucideIcons.sparkles,
                        size: 14,
                        color: AppColors.onFill,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Advisor',
                      style: AppType.body(
                        12.5,
                        weight: FontWeight.w700,
                      ).copyWith(color: c.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                for (final part in splitCode(answer))
                  part.code
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: CodeBlock(part.text),
                        )
                      : SelectableText.rich(
                          TextSpan(children: inlineCode(part.text, body, code)),
                        ),
                if (actions) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => _copy(answer),
                        icon: const Icon(LucideIcons.copy, size: 16),
                        label: const Text('Copy'),
                      ),
                      TextButton.icon(
                        onPressed: _regenerate,
                        icon: const Icon(LucideIcons.refreshCw, size: 16),
                        label: const Text('Regenerate'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _composer(BuildContext context) {
    final c = context.colors;
    final pill = OutlineInputBorder(
      borderRadius: BorderRadius.circular(22),
      borderSide: BorderSide.none,
    );
    return Container(
      color: c.surface,
      padding: const EdgeInsets.all(12),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                minLines: 1,
                maxLines: 5,
                textInputAction: TextInputAction.send,
                onSubmitted: _ask,
                decoration: InputDecoration(
                  hintText: 'Type your question…',
                  isDense: true,
                  fillColor: c.bubble,
                  border: pill,
                  enabledBorder: pill,
                  focusedBorder: pill,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'Send',
              onPressed: _loading ? null : () => _ask(_controller.text),
              style: IconButton.styleFrom(
                backgroundColor: c.primary,
                foregroundColor: AppColors.onFill,
                disabledBackgroundColor: c.primary.withValues(alpha: 0.5),
                fixedSize: const Size.square(AppSize.touch),
              ),
              icon: const Icon(LucideIcons.sendHorizontal, size: 21),
            ),
          ],
        ),
      ),
    );
  }
}
