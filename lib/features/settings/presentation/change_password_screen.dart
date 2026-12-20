import '../../../core/l10n.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/ui/buttons.dart';
import '../../../core/ui/cards.dart';
import '../../../core/ui/fields.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/type.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/password_strength.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  ({bool length, bool varied, bool different, bool matches, bool filled})
  get _rules => passwordRules(
    current: _current.text,
    next: _next.text,
    confirm: _confirm.text,
  );

  Future<void> _update() async {
    final auth = context.read<AuthService>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await auth.updatePassword(
        currentPassword: _current.text.trim(),
        newPassword: _next.text.trim(),
      );
      navigator.pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Password changed successfully')),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Error: ${authMessage(e)}')),
      );
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rules = _rules;
    final strength = passwordStrength(_next.text);
    final mismatch = _confirm.text.isNotEmpty && !rules.matches;

    Widget rule(bool ok, String label) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(
            ok ? LucideIcons.circleCheck : LucideIcons.circle,
            size: 18,
            color: ok ? c.successText : c.textFaint,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: AppType.body(
                13.5,
              ).copyWith(color: ok ? c.successText : c.textMuted),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: c.surface,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(LucideIcons.chevronLeft),
        ),
        title: Text(
          'Change password',
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              AppTextField(
                label: 'Current password',
                controller: _current,
                icon: LucideIcons.lock,
                password: true,
                autofillHints: const [AutofillHints.password],
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'New password',
                controller: _next,
                icon: LucideIcons.lockKeyhole,
                password: true,
                autofillHints: const [AutofillHints.newPassword],
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              AppCard(
                color: c.background,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        for (var i = 1; i <= 4; i++) ...[
                          Expanded(
                            child: Container(
                              height: 4,
                              decoration: BoxDecoration(
                                color: i <= strength
                                    ? [
                                        c.border,
                                        c.danger,
                                        c.live,
                                        c.starFill,
                                        c.success,
                                      ][strength]
                                    : c.border,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                              ),
                            ),
                          ),
                          if (i < 4) const SizedBox(width: 4),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                    rule(rules.length, 'At least 8 characters'),
                    rule(rules.varied, 'A number or symbol'),
                    rule(
                      rules.different,
                      'Different from your current password',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Confirm new password',
                controller: _confirm,
                icon: LucideIcons.lockKeyhole,
                password: true,
                error: mismatch ? 'Passwords do not match' : null,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 24),
              AppButton(
                label: context.tr('Update password'),
                expand: true,
                loading: _busy,
                onPressed: passwordAcceptable(rules) ? _update : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
