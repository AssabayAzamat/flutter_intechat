import '../../core/l10n.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/ui/buttons.dart';
import '../../core/ui/cards.dart';
import '../../core/ui/fields.dart';
import '../../core/ui/tokens.dart';
import '../../core/ui/type.dart';
import 'data/auth_service.dart';
import 'password_strength.dart';
import 'widgets/auth_layout.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  static const _resendAfter = 45;

  final _email = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  Timer? _timer;
  var _busy = false;
  var _sentTo = '';
  var _secondsLeft = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    final email = _email.text.trim();
    setState(() => _busy = true);
    try {
      await context.read<AuthService>().sendPasswordResetEmail(email);
      if (!mounted) return;
      _timer?.cancel();
      setState(() {
        _sentTo = email;
        _secondsLeft = _resendAfter;
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (_secondsLeft <= 1) timer.cancel();
        setState(() => _secondsLeft--);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: ${authMessage(e)}')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(LucideIcons.arrowLeft),
        ),
      ),
      form: _form(context),
    );
  }

  Widget _form(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final sent = _sentTo.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (MediaQuery.sizeOf(context).width >= kAuthSplitWidth)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(LucideIcons.arrowLeft, size: 18),
              label: Text(context.tr('Back')),
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: ExcludeSemantics(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: c.primarySoft,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Icon(LucideIcons.mail, size: 32, color: c.link),
                ),
                Positioned(
                  right: -3,
                  top: -3,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: c.live,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.surface, width: 3),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text('Reset your password', style: text.headlineMedium),
        const SizedBox(height: 8),
        Text(
          "Enter the email you signed up with and we'll send you a link to "
          'choose a new password.',
          style: text.bodyMedium?.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: 24),
        Form(
          key: _formKey,
          child: AppTextField(
            label: 'Email',
            hint: 'you@company.kz',
            controller: _email,
            icon: LucideIcons.mail,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            onSubmitted: (_) => _send(),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter your email';
              }
              if (!value.contains('@') || !value.contains('.')) {
                return 'Please enter a valid email';
              }
              return null;
            },
          ),
        ),
        const SizedBox(height: 20),
        if (sent) ...[
          AppCard(
            color: c.successSoft,
            borderColor: c.successSoft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(LucideIcons.circleCheck, color: c.successText),
                const SizedBox(width: 12),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: 'Check your inbox. We sent a link to ',
                      children: [
                        TextSpan(
                          text: _sentTo,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const TextSpan(
                          text: '. It may take a minute; look in spam too.',
                        ),
                      ],
                    ),
                    style: AppType.body(14).copyWith(color: c.successText),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppButton(
            label: _secondsLeft > 0
                ? 'Resend in 0:${_secondsLeft.toString().padLeft(2, '0')}'
                : 'Resend link',
            kind: AppButtonKind.soft,
            expand: true,
            loading: _busy,
            onPressed: _secondsLeft > 0 ? null : _send,
          ),
        ] else
          AppButton(
            label: 'Send reset link',
            expand: true,
            loading: _busy,
            onPressed: _send,
          ),
        const SizedBox(height: 12),
        Center(
          child: TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Back to sign in'),
          ),
        ),
      ],
    );
  }
}
