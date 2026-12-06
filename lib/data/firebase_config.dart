import 'package:firebase_core/firebase_core.dart';

/// Firebase settings.
///
/// Two ways to fill these in, both explained in docs/SETUP.md:
///
///  1. Paste your values below (easiest, keeps everything in one file).
///  2. Keep them out of the repo and pass them at build time:
///
///     flutter run --dart-define-from-file=firebase.env.json
///
/// The placeholders below are what "not configured" looks like. When they are
/// still in place the app runs in single-device mode and everything works
/// locally; add real values and the same build shares data between phones.
class FirebaseConfig {
  const FirebaseConfig._();

  static const String _placeholder = 'PASTE_ME';

  static const String apiKey =
      String.fromEnvironment('FIREBASE_API_KEY', defaultValue: _placeholder);
  static const String appId =
      String.fromEnvironment('FIREBASE_APP_ID', defaultValue: _placeholder);
  static const String messagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
    defaultValue: _placeholder,
  );
  static const String projectId =
      String.fromEnvironment('FIREBASE_PROJECT_ID', defaultValue: _placeholder);
  static const String storageBucket = String.fromEnvironment(
    'FIREBASE_STORAGE_BUCKET',
    defaultValue: _placeholder,
  );
  static const String authDomain = String.fromEnvironment(
    'FIREBASE_AUTH_DOMAIN',
    defaultValue: '',
  );
  static const String iosBundleId =
      String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID', defaultValue: '');

  static bool get isConfigured =>
      apiKey != _placeholder &&
      appId != _placeholder &&
      projectId != _placeholder &&
      apiKey.isNotEmpty &&
      appId.isNotEmpty &&
      projectId.isNotEmpty;

  static FirebaseOptions get options => FirebaseOptions(
        apiKey: apiKey,
        appId: appId,
        messagingSenderId: messagingSenderId,
        projectId: projectId,
        storageBucket: storageBucket,
        authDomain: authDomain.isEmpty ? null : authDomain,
        iosBundleId: iosBundleId.isEmpty ? null : iosBundleId,
      );
}
