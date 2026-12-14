import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Target Firebase environment selected via `--dart-define=APP_ENV=dev|prod`.
enum AppEnvironment {
  dev('DEV'),
  prod('PROD');

  const AppEnvironment(this.label);

  /// Uppercase short display label for diagnostics (`'DEV'` or `'PROD'`).
  final String label;

  /// Resolves the active environment from `APP_ENV` compile-time define.
  static AppEnvironment fromDefine() {
    const rawEnv = String.fromEnvironment('APP_ENV', defaultValue: 'dev');
    return switch (rawEnv.trim().toLowerCase()) {
      'prod' || 'production' => AppEnvironment.prod,
      _ => AppEnvironment.dev,
    };
  }
}

/// Default [FirebaseOptions] for TelU Carwash POS (`telucarwash-d3945`).
///
/// Example:
/// ```dart
/// import 'firebase/firebase_options.dart';
/// // ...
/// await Firebase.initializeApp(
///   options: DefaultFirebaseOptions.currentPlatform,
/// );
/// ```
class DefaultFirebaseOptions {
  const DefaultFirebaseOptions._();

  /// Returns [FirebaseOptions] for the current platform and active [AppEnvironment].
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web - '
        'you can reconfigure this by running the FlutterFire CLI again.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return forEnvironment(AppEnvironment.fromDefine());
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for '
          '${defaultTargetPlatform.name} - '
          'only Android is configured for TelU Carwash POS.',
        );
    }
  }

  /// Resolves Android [FirebaseOptions] for the specified [env].
  static FirebaseOptions forEnvironment(AppEnvironment env) {
    return switch (env) {
      AppEnvironment.dev => dev,
      AppEnvironment.prod => prod,
    };
  }

  /// Active Android [FirebaseOptions] resolved from [AppEnvironment.fromDefine].
  static FirebaseOptions get android =>
      forEnvironment(AppEnvironment.fromDefine());

  /// Shared live TelU Carwash (`telucarwash-d3945`) Android Firebase options.
  static const FirebaseOptions _teluCarwashAndroid = FirebaseOptions(
    apiKey: 'AIzaSyCSCdPcVQYd8SntiekymzCafSI1_F2qwms',
    appId: '1:283179803016:android:76b0647e90130f1596da3d',
    messagingSenderId: '283179803016',
    projectId: 'telucarwash-d3945',
    storageBucket: 'telucarwash-d3945.firebasestorage.app',
  );

  /// Development Android Firebase configuration (`telucarwash-d3945`).
  static const FirebaseOptions dev = _teluCarwashAndroid;

  /// Production Android Firebase configuration (`telucarwash-d3945`).
  static const FirebaseOptions prod = _teluCarwashAndroid;
}
