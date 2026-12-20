import '../../core/l10n.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/ui/brand.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/chips.dart';
import '../../core/ui/fields.dart';
import '../../core/ui/tokens.dart';
import '../../core/ui/type.dart';
import 'data/auth_service.dart';
import 'password_strength.dart';
import 'username.dart';
import 'widgets/auth_layout.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  static const _specializations = [
    'Frontend',
    'Backend',
    'Mobile',
    'DevOps',
    'Data Science',
    'Full Stack',
  ];

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _bio = TextEditingController();

  var _step = 0;
  var _specialization = 'Full Stack';
  var _acceptedTerms = false;
  var _busy = false;

  @override
  void dispose() {
    for (final controller in [_name, _username, _email, _password, _bio]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _next() {
    if (!_formKey.currentState!.validate()) return;
    if (!_acceptedTerms) {
      return _say('Please accept the Terms of Service');
    }
    setState(() => _step = 1);
  }

  Future<void> _create() async {
    setState(() => _busy = true);
    try {
      await context.read<AuthService>().signUp(
        email: _email.text.trim(),
        password: _password.text.trim(),
        name: _name.text.trim(),
        username: _username.text.trim(),
        bio: '$_specialization Developer | ${_bio.text.trim()}',
      );
      if (mounted) Navigator.popUntil(context, (route) => route.isFirst);
    } catch (e) {
      // The account failed (taken username, weak password): back to step 1.
      if (mounted) setState(() => _step = 0);
      _say('Error: ${authMessage(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _google() async {
    setState(() => _busy = true);
    try {
      await context.read<AuthService>().signInWithGoogle();
      if (mounted) Navigator.popUntil(context, (route) => route.isFirst);
    } catch (e) {
      _say('Google Sign-up failed: ${authMessage(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _back() {
    if (_step == 1) {
      setState(() => _step = 0);
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AuthLayout(
        formWidth: 440,
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Back',
            onPressed: _back,
            icon: const Icon(LucideIcons.arrowLeft),
          ),
        ),
        form: _form(context),
      ),
    );
  }

  Widget _form(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;

    Widget bar(bool on) => Expanded(
      child: Container(
        height: 4,
        decoration: BoxDecoration(
          color: on ? c.primary : c.border,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Only wide screens have no app bar with a back button.
        if (MediaQuery.sizeOf(context).width >= kAuthSplitWidth)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _back,
              icon: const Icon(LucideIcons.arrowLeft, size: 18),
              label: Text(context.tr('Back')),
            ),
          ),
        Text('Create your account', style: text.headlineMedium),
        const SizedBox(height: 14),
        Semantics(
          label: 'Step ${_step + 1} of 2',
          child: Row(
            children: [bar(true), const SizedBox(width: 6), bar(_step == 1)],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Step ${_step + 1} of 2',
          style: AppType.body(12.5).copyWith(color: c.textMuted),
        ),
        const SizedBox(height: 20),
        // Both steps stay in the tree so step 1 keeps what was typed.
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Offstage(offstage: _step != 0, child: _stepOne(context)),
              Offstage(offstage: _step != 1, child: _stepTwo()),
            ],
          ),
        ),
        const SizedBox(height: 24),
        if (_step == 0) ...[
          AppButton(label: 'Continue', expand: true, onPressed: _next),
          const SizedBox(height: 20),
          const OrDivider(),
          const SizedBox(height: 20),
          AppButton(
            label: 'Continue with Google',
            kind: AppButtonKind.outline,
            leading: const GoogleLogo(),
            expand: true,
            onPressed: _busy ? null : _google,
          ),
        ] else
          AppButton(
            label: 'Create account',
            expand: true,
            loading: _busy,
            onPressed: _create,
          ),
        const SizedBox(height: 20),
        AuthSwitch(
          prompt: 'Have an account?',
          action: 'Sign in',
          onTap: () => Navigator.popUntil(context, (route) => route.isFirst),
        ),
      ],
    );
  }

  Widget _stepOne(BuildContext context) {
    final c = context.colors;
    final username = normalizeUsername(_username.text);
    final strength = passwordStrength(_password.text);
    final strengthColor = [
      c.border,
      c.danger,
      c.live,
      c.starFill,
      c.success,
    ][strength];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          label: 'Full name',
          hint: 'Aigerim Sadykova',
          controller: _name,
          icon: LucideIcons.user,
          autofillHints: const [AutofillHints.name],
          validator: (v) =>
              (v ?? '').trim().isEmpty ? 'Name is required' : null,
        ),
        const SizedBox(height: 16),
        AppTextField(
          label: context.tr('Username'),
          hint: 'username',
          controller: _username,
          username: true,
          // Only the format is known here; a taken name is reported on submit.
          success: username.isNotEmpty && validateUsername(username) == null
              ? 'Looks good'
              : null,
          onChanged: (_) => setState(() {}),
          validator: validateUsername,
        ),
        const SizedBox(height: 16),
        AppTextField(
          label: 'Email',
          hint: 'you@company.kz',
          controller: _email,
          icon: LucideIcons.mail,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          validator: (v) {
            if ((v ?? '').isEmpty) return 'Email is required';
            if (!v!.contains('@')) return 'Invalid email';
            return null;
          },
        ),
        const SizedBox(height: 16),
        AppTextField(
          label: 'Password',
          hint: 'At least 6 characters',
          controller: _password,
          icon: LucideIcons.lock,
          password: true,
          autofillHints: const [AutofillHints.newPassword],
          onChanged: (_) => setState(() {}),
          validator: (v) {
            if ((v ?? '').isEmpty) return 'Password is required';
            if (v!.length < 6) return 'Min 6 characters';
            return null;
          },
        ),
        const SizedBox(height: 8),
        Semantics(
          label: strength == 0
              ? 'Password strength'
              : 'Password strength: ${passwordStrengthLabel(strength)}',
          child: Row(
            children: [
              for (var i = 1; i <= 4; i++) ...[
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    height: 4,
                    decoration: BoxDecoration(
                      color: i <= strength ? strengthColor : c.border,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
                if (i < 4) const SizedBox(width: 4),
              ],
              SizedBox(
                width: 56,
                child: Text(
                  passwordStrengthLabel(strength),
                  textAlign: TextAlign.right,
                  style: AppType.body(12.5).copyWith(color: c.textMuted),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'What do you build?',
          style: AppType.body(
            13.5,
            weight: FontWeight.w600,
          ).copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          children: [
            for (final value in _specializations)
              AppChip(
                label: value,
                selected: _specialization == value,
                onTap: () => setState(() => _specialization = value),
              ),
          ],
        ),
        const SizedBox(height: 12),
        // The whole row toggles; the box alone is too small a target.
        InkWell(
          onTap: () => setState(() => _acceptedTerms = !_acceptedTerms),
          borderRadius: BorderRadius.circular(AppRadius.small),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.touch),
            child: Row(
              children: [
                Checkbox(
                  value: _acceptedTerms,
                  onChanged: (v) => setState(() => _acceptedTerms = v!),
                ),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: 'I agree to the ',
                      children: [
                        TextSpan(
                          text: 'Terms of Service',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: c.text,
                          ),
                        ),
                        const TextSpan(text: ' and '),
                        TextSpan(
                          text: 'Privacy Policy',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: c.text,
                          ),
                        ),
                      ],
                    ),
                    style: AppType.body(13.5).copyWith(color: c.textMuted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _stepTwo() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppTextField(
        label: 'Bio (optional)',
        hint: 'What are you working on?',
        controller: _bio,
        maxLines: 4,
      ),
    ],
  );
}
