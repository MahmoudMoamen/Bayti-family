import 'package:firebase_core/firebase_core.dart';

/// Firebase settings.
///
/// A build is either **configured** (a real project was compiled in) or it is
/// not. There is no middle state: if these values are missing, empty or still
/// the placeholders below, the app runs on this device only and never calls
/// Firebase at all. That is deliberate. A half filled config produces the
/// worst possible experience, a sign-in screen that fails with
/// "API key not valid" after the user has typed their number.
///
/// Two ways to fill these in, both explained in docs/SETUP.md:
///
///  1. Paste your values below (easiest, keeps everything in one file).
///  2. Keep them out of the repo and pass them at build time:
///
///     flutter run --dart-define-from-file=firebase.env.json
///
/// NEVER ship a build with the placeholders below in it. They are spelled out
/// in full so a grep for `PASTE_ME` finds every one of them.
class FirebaseConfig {
  const FirebaseConfig._();

  /// Every placeholder starts with this. Nothing that starts with it is ever
  /// treated as a real value.
  static const String placeholderPrefix = 'PASTE_ME_';

  static const String apiKey =
      String.fromEnvironment('FIREBASE_API_KEY', defaultValue: 'PASTE_ME_API_KEY');
  static const String appId =
      String.fromEnvironment('FIREBASE_APP_ID', defaultValue: 'PASTE_ME_APP_ID');
  static const String messagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
    defaultValue: 'PASTE_ME_SENDER_ID',
  );
  static const String projectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
    defaultValue: 'PASTE_ME_PROJECT_ID',
  );
  static const String storageBucket = String.fromEnvironment(
    'FIREBASE_STORAGE_BUCKET',
    defaultValue: 'PASTE_ME_STORAGE_BUCKET',
  );
  static const String authDomain = String.fromEnvironment(
    'FIREBASE_AUTH_DOMAIN',
    defaultValue: '',
  );
  static const String iosBundleId =
      String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID', defaultValue: '');

  static final RegExp _apiKeyShape = RegExp(r'^AIza[0-9A-Za-z_-]{35}$');
  static final RegExp _appIdShape =
      RegExp(r'^1:[0-9]{6,}:(android|ios|web):[0-9a-f]{6,}$');
  static final RegExp _projectIdShape = RegExp(r'^[a-z0-9][a-z0-9-]{3,28}[a-z0-9]$');
  static final RegExp _senderIdShape = RegExp(r'^[0-9]{6,}$');

  /// Null when the compiled in values look like a real Firebase project,
  /// otherwise a short reason. Used by the bootstrap and by the tests.
  static String? get problem => validate(
        apiKey: apiKey,
        appId: appId,
        projectId: projectId,
        messagingSenderId: messagingSenderId,
      );

  /// True only when every required value is present and shaped like the real
  /// thing. Anything else means "not configured", which means local mode.
  static bool get isConfigured => problem == null;

  static String? validate({
    required String apiKey,
    required String appId,
    required String projectId,
    required String messagingSenderId,
  }) {
    if (_isPlaceholder(apiKey)) return 'no Firebase API key was compiled in';
    if (_isPlaceholder(appId)) return 'no Firebase app id was compiled in';
    if (_isPlaceholder(projectId)) return 'no Firebase project id was compiled in';
    if (_isPlaceholder(messagingSenderId)) {
      return 'no Firebase sender id was compiled in';
    }
    if (!_apiKeyShape.hasMatch(apiKey)) {
      return 'the Firebase API key does not look like a key';
    }
    if (!_appIdShape.hasMatch(appId)) {
      return 'the Firebase app id does not look like an app id';
    }
    if (!_projectIdShape.hasMatch(projectId)) {
      return 'the Firebase project id does not look like a project id';
    }
    if (!_senderIdShape.hasMatch(messagingSenderId)) {
      return 'the Firebase sender id is not a number';
    }
    return null;
  }

  static bool _isPlaceholder(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ||
        trimmed.startsWith(placeholderPrefix) ||
        trimmed == 'PASTE_ME';
  }

  /// Only valid when [isConfigured] is true. Starting Firebase with anything
  /// else is what produced "API key not valid" on a phone, so the bootstrap
  /// checks [problem] before it ever gets here.
  static FirebaseOptions get options {
    assert(isConfigured, 'FirebaseConfig.options used without a real config');
    return FirebaseOptions(
      apiKey: apiKey,
      appId: appId,
      messagingSenderId: messagingSenderId,
      projectId: projectId,
      storageBucket: storageBucket.isEmpty ||
              storageBucket.startsWith(placeholderPrefix)
          ? null
          : storageBucket,
      authDomain: authDomain.isEmpty ? null : authDomain,
      iosBundleId: iosBundleId.isEmpty ? null : iosBundleId,
    );
  }
}
