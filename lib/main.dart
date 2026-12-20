import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/l10n.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'core/ui/gallery.dart';
import 'features/auth/auth_gate.dart';
import 'features/auth/data/auth_service.dart';
import 'features/auth/login_screen.dart';
import 'features/home/home_screen.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // flutter run --dart-define=UI_GALLERY=true: the components, no sign-in.
  if (kDebugMode && const bool.fromEnvironment('UI_GALLERY') ||
      const bool.fromEnvironment('UI_GALLERY_RELEASE')) {
    runApp(const UiGalleryApp());
    return;
  }
  // flutter run --dart-define=USE_EMULATORS=true
  const emulators = bool.fromEnvironment('USE_EMULATORS');
  final options = DefaultFirebaseOptions.currentPlatform;
  await Firebase.initializeApp(
    options: emulators
        ? options.copyWith(
            // A fake key: a request that misses the emulator must fail.
            apiKey: 'demo-api-key',
            projectId: 'demo-intechat',
            storageBucket: 'demo-intechat.appspot.com',
          )
        : options,
  );
  if (emulators) {
    await FirebaseAuth.instance.useAuthEmulator('localhost', 9099);
    FirebaseFirestore.instance.useFirestoreEmulator('localhost', 8085);
    await FirebaseStorage.instance.useStorageEmulator('localhost', 9199);
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeNotifier()),
        ChangeNotifierProvider(create: (_) => LocaleNotifier()),
        ChangeNotifierProvider(create: (_) => AuthService()),
      ],
      child: Consumer2<ThemeNotifier, LocaleNotifier>(
        builder: (context, themeNotifier, language, child) {
          return MaterialApp(
            title: 'InteChat',
            locale: language.locale,
            supportedLocales: [for (final l in kLanguages) Locale(l.code)],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeNotifier.isDark ? ThemeMode.dark : ThemeMode.light,
            home: child,
          );
        },
        child: Consumer<AuthService>(
          builder: (context, auth, _) => AuthGate(
            authChanges: auth.authChanges,
            isProvisioning: auth.isProvisioning,
            signedIn: const HomeScreen(),
            signedOut: const LoginScreen(),
          ),
        ),
      ),
    );
  }
}
