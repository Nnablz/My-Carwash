import 'package:cloud_firestore/cloud_firestore.dart'
    show FirebaseFirestore, Settings;
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:firebase_core/firebase_core.dart' show Firebase;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'di/providers.dart';
import 'firebase/firebase_options.dart';
import 'screens/home_screen.dart';
import 'theme/clearwash_theme.dart';

/// Bootstrap entrypoint initializing Firebase Auth (anonymous) and Cloud
/// Firestore for TelU Carwash POS (`telucarwash-d3945`), falling back safely
/// to local storage when offline or on non-Android platforms.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final appEnv = AppEnvironment.fromDefine();
  final firebaseReady = await _bootstrapFirebase(appEnv);

  runApp(
    ProviderScope(
      overrides: [
        appEnvironmentProvider.overrideWithValue(appEnv),
        isFirebaseReadyProvider.overrideWithValue(firebaseReady),
      ],
      child: const ClearWashApp(),
    ),
  );
}

Future<bool> _bootstrapFirebase(AppEnvironment appEnv) async {
  try {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    final options = DefaultFirebaseOptions.forEnvironment(appEnv);
    if (options.apiKey.startsWith('AIzaSyDummyKey')) {
      return false;
    }
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: options);
    }
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
    );
    if (FirebaseAuth.instance.currentUser == null) {
      await FirebaseAuth.instance.signInAnonymously();
    }
    return true;
  } catch (_) {
    return false;
  }
}

/// Root widget for the TelU Carwash POS application.
class ClearWashApp extends StatelessWidget {
  const ClearWashApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: ClearWashTheme.actionCobalt,
      primary: ClearWashTheme.actionCobalt,
      secondary: ClearWashTheme.slateInk,
      surface: Colors.white,
    );

    return MaterialApp(
      title: 'TelU Carwash POS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: ClearWashTheme.canvas,
        splashFactory: InkSparkle.splashFactory,
        appBarTheme: const AppBarTheme(
          backgroundColor: ClearWashTheme.surfaceCard,
          foregroundColor: ClearWashTheme.slateInk,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: ClearWashTheme.surfaceCard,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: ClearWashTheme.borderHairline),
          ),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: ClearWashTheme.surfaceCard,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: ClearWashTheme.borderHairline),
          ),
        ),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: ClearWashTheme.brandDark,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: ClearWashTheme.surfaceCard,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: ClearWashTheme.borderHairline),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: ClearWashTheme.borderHairline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(
              color: ClearWashTheme.actionCobalt,
              width: 1.5,
            ),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: ClearWashTheme.actionCobalt,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 48),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: ClearWashTheme.actionCobalt,
            minimumSize: const Size(0, 48),
            side: const BorderSide(color: ClearWashTheme.purpleLight),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        dividerTheme: const DividerThemeData(
          color: ClearWashTheme.borderHairline,
          thickness: 1,
          space: 1,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
