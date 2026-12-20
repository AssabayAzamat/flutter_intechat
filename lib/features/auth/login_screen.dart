import '../../core/l10n.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/ui/brand.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/fields.dart';
import 'data/auth_service.dart';
import 'forgot_password_screen.dart';
import 'password_strength.dart';
import 'signup_screen.dart';
import 'widgets/auth_layout.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _signIn() async {
    if (_email.text.isEmpty || _password.text.isEmpty) {
      return _say('Please fill in all fields');
    }
    setState(() => _busy = true);
    try {
      await context.read<AuthService>().signIn(
        email: _email.text.trim(),
        password: _password.text.trim(),
      );
    } catch (e) {
      _say('Error: ${authMessage(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _google() async {
    setState(() => _busy = true);
    try {
      await context.read<AuthService>().signInWithGoogle();
    } catch (e) {
      _say('Google Sign-in failed: ${authMessage(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(hero: const AuthHero(), form: _form(context));
  }

  Widget _form(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= kAuthSplitWidth;
    final text = Theme.of(context).textTheme;

    final google = AppButton(
      label: 'Continue with Google',
      kind: AppButtonKind.outline,
      leading: const GoogleLogo(),
      expand: true,
      onPressed: _busy ? null : _google,
    );
    final fields = [
      AppTextField(
        label: 'Work email',
        hint: 'you@company.kz',
        controller: _email,
        icon: LucideIcons.mail,
        keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email],
      ),
      const SizedBox(height: 18),
      AppTextField(
        label: 'Password',
        controller: _password,
        icon: LucideIcons.lock,
        password: true,
        autofillHints: const [AutofillHints.password],
        onSubmitted: (_) => _signIn(),
      ),
      Align(
        alignment: Alignment.centerRight,
        child: TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
          ),
          child: const Text('Forgot password?'),
        ),
      ),
      AppButton(
        label: context.tr('Sign in'),
        expand: true,
        loading: _busy,
        onPressed: _signIn,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (wide) ...[
          Text('Welcome back', style: text.headlineMedium),
          const SizedBox(height: 6),
          Text(
            'Sign in to continue to InteChat.',
            style: text.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          google,
          const SizedBox(height: 20),
          const OrDivider(label: 'or with email'),
          const SizedBox(height: 20),
          ...fields,
        ] else ...[
          ...fields,
          const SizedBox(height: 20),
          const OrDivider(),
          const SizedBox(height: 20),
          google,
        ],
        SizedBox(height: wide ? 24 : 32),
        AuthSwitch(
          prompt: 'New to InteChat?',
          action: 'Create an account',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SignupScreen()),
          ),
        ),
      ],
    );
  }
}
