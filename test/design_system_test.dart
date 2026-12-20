import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:it_hub/core/theme.dart';
import 'package:it_hub/core/ui/buttons.dart';
import 'package:it_hub/core/ui/chips.dart';
import 'package:it_hub/core/ui/gallery.dart';
import 'package:it_hub/core/ui/messages.dart';
import 'package:it_hub/core/ui/tokens.dart';
import 'package:it_hub/core/ui/type.dart';

/// WCAG contrast ratio.
double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05));
}

void main() {
  setUpAll(() => AppType.useWebFonts = false);

  test('body text is readable in both themes', () {
    for (final c in [AppColors.light, AppColors.dark]) {
      for (final ground in [c.surface, c.background, c.bubble]) {
        expect(contrast(c.text, ground), greaterThan(4.5));
        expect(contrast(c.textMuted, ground), greaterThan(4.5));
      }
      expect(contrast(AppColors.onFill, c.primary), greaterThan(4.5));
      expect(contrast(AppColors.onLive, c.live), greaterThan(4.5));
      expect(contrast(c.onPrimarySoft, c.primarySoft), greaterThan(4.5));
    }
  });

  test('fenced code is split from the message', () {
    expect(splitCode('hi'), [(code: false, text: 'hi')]);
    expect(splitCode('a\n```dart\nvar x;\n```\nb'), [
      (code: false, text: 'a'),
      (code: true, text: 'var x;'),
      (code: false, text: 'b'),
    ]);
    expect(splitCode('half ``` fence'), [
      (code: false, text: 'half ``` fence'),
    ]);
  });

  test('an avatar tone is stable for a user', () {
    expect(avatarTone('uid-1'), avatarTone('uid-1'));
  });

  testWidgets('a count pill is only as wide as its number', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: CountPill(15))),
      ),
    );
    expect(tester.getSize(find.byType(CountPill)).width, lessThan(48));
  });

  testWidgets(
    'buttons keep their size on a desktop-like platform',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Column(
              children: [
                AppButton(label: 'Sign in', expand: true, onPressed: () {}),
                AppButton(label: 'Soft', onPressed: () {}),
              ],
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byType(AppButton).first).height, 52);
      expect(
        tester.getSize(find.byType(AppButton).last).height,
        greaterThanOrEqualTo(44),
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  // The narrowest phone with large text: nothing may overflow.
  testWidgets('gallery fits 360px at 1.3x text in both themes', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(const UiGalleryApp());
    for (var theme = 0; theme < 2; theme++) {
      for (var i = 0; i < 14; i++) {
        await tester.drag(find.byType(ListView), const Offset(0, -600));
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
      }
      for (var i = 0; i < 14; i++) {
        await tester.drag(find.byType(ListView), const Offset(0, 600));
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.tap(find.byTooltip('Switch theme'));
      await tester.pump(const Duration(milliseconds: 300));
    }
  });
}
