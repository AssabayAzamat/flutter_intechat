import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:it_hub/core/theme.dart';
import 'package:it_hub/core/ui/type.dart';
import 'package:it_hub/features/auth/forgot_password_screen.dart';
import 'package:it_hub/features/auth/login_screen.dart';
import 'package:it_hub/features/auth/password_strength.dart';
import 'package:it_hub/features/auth/signup_screen.dart';

Widget app(Widget home, {bool dark = false}) => MaterialApp(
  theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
  home: home,
);

void main() {
  setUpAll(() => AppType.useWebFonts = false);

  test('password strength rises with variety and never rewards short ones', () {
    expect(passwordStrength(''), 0);
    expect(passwordStrength('abc'), 1);
    expect(passwordStrength('Abc1!'), 1, reason: 'under 8 characters');
    expect(passwordStrength('abcdefgh'), 1);
    expect(passwordStrength('abcdefg1'), 2);
    expect(passwordStrength('Abcdefg1'), 3);
    expect(passwordStrength('Abcdefg1!'), 4);
    expect(passwordStrengthLabel(4), 'Strong');
  });

  test('sign-in failures read as sentences', () {
    expect(
      authMessage('[firebase_auth/invalid-credential] The supplied auth'),
      'Wrong email or password',
    );
    expect(
      authMessage(Exception('Username already taken')),
      'Username already taken',
    );
    expect(authMessage('[firebase_auth/unheard-of] odd'), contains('odd'));
  });

  // Phone, tablet and the split layout, at large text, in both themes.
  for (final width in [360.0, 390.0, 768.0, 1023.0, 1024.0, 1440.0]) {
    for (final dark in [false, true]) {
      testWidgets(
        'auth screens fit ${width.toInt()}px ${dark ? 'dark' : 'light'}',
        (tester) async {
          tester.view.physicalSize = Size(width, 800);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 1.3;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

          for (final screen in [
            const LoginScreen(),
            const SignupScreen(),
            const ForgotPasswordScreen(),
          ]) {
            await tester.pumpWidget(app(screen, dark: dark));
            await tester.pump(const Duration(milliseconds: 300));
            expect(tester.takeException(), isNull, reason: '$screen');
            // To the bottom of the form.
            await tester.drag(
              find.byType(SingleChildScrollView).first,
              const Offset(0, -2000),
            );
            await tester.pump(const Duration(milliseconds: 100));
            expect(tester.takeException(), isNull, reason: '$screen scrolled');
          }
        },
      );
    }
  }

  testWidgets('sign-up asks for the terms, then moves to step 2', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(app(const SignupScreen()));
    expect(find.text('Step 1 of 2'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Name is required'), findsOneWidget);
    expect(find.text('Username is required'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Aigerim');
    await tester.enterText(fields.at(1), 'aigerim_s');
    await tester.enterText(fields.at(2), 'a@b.kz');
    await tester.enterText(fields.at(3), 'Abcdefg1!');
    await tester.pump();
    expect(find.text('Looks good'), findsOneWidget);
    expect(find.text('Strong'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Step 1 of 2'), findsOneWidget, reason: 'terms missing');

    await tester.tap(find.textContaining('I agree to the'));
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Step 2 of 2'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
  });
}
