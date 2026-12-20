import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:it_hub/core/theme.dart';
import 'package:it_hub/core/ui/highlight.dart';
import 'package:it_hub/core/ui/type.dart';
import 'package:it_hub/features/ai_advisor/presentation/ai_chat_screen.dart';
import 'package:it_hub/features/auth/password_strength.dart';
import 'package:it_hub/features/notifications/notifications_screen.dart';
import 'package:it_hub/features/settings/presentation/change_password_screen.dart';

void main() {
  setUpAll(() => AppType.useWebFonts = false);

  test('a search marks every match and keeps the original letters', () {
    expect(splitMatches('Flutter mentors', 'flu'), [
      (text: 'Flu', match: true),
      (text: 'tter mentors', match: false),
    ]);
    expect(splitMatches('banana', 'an'), [
      (text: 'b', match: false),
      (text: 'an', match: true),
      (text: 'an', match: true),
      (text: 'a', match: false),
    ]);
    expect(splitMatches('abc', ' '), [(text: 'abc', match: false)]);
    expect(splitMatches('', 'a'), [(text: '', match: false)]);
  });

  test('ages are short', () {
    final now = DateTime(2026, 12, 21, 12);
    String f(Duration d) => ago(now.subtract(d), now);
    expect(f(const Duration(seconds: 10)), 'now');
    expect(f(const Duration(minutes: 5)), '5m');
    expect(f(const Duration(hours: 3)), '3h');
    expect(f(const Duration(days: 2)), '2d');
  });

  test('inline code in an answer becomes its own span', () {
    const body = TextStyle(fontSize: 14);
    const code = TextStyle(fontSize: 13);
    final spans = inlineCode('Use `select` here', body, code).cast<TextSpan>();
    expect([for (final s in spans) s.text], ['Use ', 'select', ' here']);
    expect(spans[1].style, code);
    final odd = inlineCode('a ` b', body, code).cast<TextSpan>();
    expect(odd.single.text, 'a ` b');
  });

  test('a new password has to meet every rule', () {
    bool ok(String current, String next, String confirm) => passwordAcceptable(
      passwordRules(current: current, next: next, confirm: confirm),
    );
    expect(ok('old', 'newpass12', 'newpass12'), isTrue);
    expect(ok('', 'newpass12', 'newpass12'), isFalse, reason: 'no current');
    expect(ok('old', 'short1', 'short1'), isFalse, reason: 'too short');
    expect(ok('old', 'onlyletters', 'onlyletters'), isFalse, reason: 'plain');
    expect(ok('newpass12', 'newpass12', 'newpass12'), isFalse, reason: 'same');
    expect(ok('old', 'newpass12', 'newpass13'), isFalse, reason: 'mismatch');
  });

  Widget app(Widget home, {bool dark = false}) => MaterialApp(
    theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
    home: home,
  );

  for (final width in [360.0, 390.0, 768.0, 1440.0]) {
    for (final dark in [false, true]) {
      testWidgets('password and AI screens fit ${width.toInt()}px '
          '${dark ? 'dark' : 'light'} at 1.3x text', (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        for (final screen in [
          const ChangePasswordScreen(),
          const AiChatScreen(),
        ]) {
          await tester.pumpWidget(app(screen, dark: dark));
          await tester.pump();
          expect(tester.takeException(), isNull, reason: '$screen');
        }
      });
    }
  }

  testWidgets('the update button waits until the password is valid', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(500, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(app(const ChangePasswordScreen()));
    FilledButton button() => tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Update password'),
    );
    expect(button().onPressed, isNull);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'oldpass');
    await tester.enterText(fields.at(1), 'newpass12');
    await tester.enterText(fields.at(2), 'newpass1');
    await tester.pump();
    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(button().onPressed, isNull);

    await tester.enterText(fields.at(2), 'newpass12');
    await tester.pump();
    expect(find.text('Passwords do not match'), findsNothing);
    expect(button().onPressed, isNotNull);
  });

  testWidgets('a failed question shows the error and a retry', (tester) async {
    tester.view.physicalSize = const Size(500, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(app(const AiChatScreen()));
    expect(find.text('Hello, need tech help?'), findsOneWidget);
    await tester.tap(find.text('Explain Kubernetes to a mobile developer'));
    await tester.pump(const Duration(milliseconds: 100));
    // Without Firebase in the test the request fails; the user can try again.
    expect(find.text('Try again'), findsOneWidget);
    expect(
      find.text('Explain Kubernetes to a mobile developer'),
      findsOneWidget,
    );
  });
}
