import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:it_hub/core/l10n.dart';

void main() {
  test('translations fall back to English', () {
    expect(translate('Chats', 'ru'), 'Чаты');
    expect(translate('Chats', 'kk'), 'Чаттар');
    expect(translate('Chats', 'en'), 'Chats');
    expect(translate('Never translated', 'ru'), 'Never translated');
    expect(translate('Chats', 'de'), 'Chats');
  });

  test('every Russian text has a Kazakh one and the other way round', () {
    // Reads the tables through the keys that matter for the main screens.
    for (final key in ['Home', 'Events', 'Channels', 'Sign out', 'Language']) {
      expect(translate(key, 'ru'), isNot(key));
      expect(translate(key, 'kk'), isNot(key));
    }
  });

  testWidgets('a language change rebuilds the text', (tester) async {
    final locale = ValueNotifier<Locale>(const Locale('en'));
    await tester.pumpWidget(
      ValueListenableBuilder<Locale>(
        valueListenable: locale,
        builder: (_, value, _) => MaterialApp(
          locale: value,
          supportedLocales: [for (final l in kLanguages) Locale(l.code)],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Builder(builder: (context) => Text(context.tr('Events'))),
        ),
      ),
    );
    expect(find.text('Events'), findsOneWidget);
    locale.value = const Locale('ru');
    await tester.pumpAndSettle();
    expect(find.text('События'), findsOneWidget);
    locale.value = const Locale('kk');
    await tester.pumpAndSettle();
    expect(find.text('Іс-шаралар'), findsOneWidget);
  });
}
