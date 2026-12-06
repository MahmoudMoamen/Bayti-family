import 'package:bayti_family/bootstrap.dart';
import 'package:bayti_family/data/backend.dart';
import 'package:bayti_family/data/firebase_config.dart';
import 'package:bayti_family/data/key_value_store.dart';
import 'package:bayti_family/data/local_backend.dart';
import 'package:bayti_family/services/app_settings.dart';
import 'package:bayti_family/services/friendly_errors.dart';
import 'package:bayti_family/services/link_launcher.dart';
import 'package:bayti_family/services/location_service.dart';
import 'package:bayti_family/state/app_controller.dart';
import 'package:flutter_test/flutter_test.dart';


/// Stands in for a Firebase build whose project does not actually work.
class _BrokenFirebase extends LocalBackend {
  _BrokenFirebase(super.store);

  @override
  BackendMode get mode => BackendMode.firebase;

  @override
  String get modeLabel => 'Firebase · shared';

  @override
  Future<AuthChallenge> startPhoneSignIn(String phone) async {
    throw Exception(
      'An internal error has occurred. [ API key not valid. '
      'Please pass a valid API key. ]',
    );
  }
}

/// A key shaped like a real Firebase one: "AIza" plus 35 url safe characters.
const String _realKey = 'AIzaSyD-1234567890abcdefghijklmnopqrstu';
const String _realAppId = '1:1234567890:android:0123456789abcdef';
const String _realProject = 'bayti-family-2026';
const String _realSender = '1234567890';

void main() {
  group('Firebase config is either real or absent', () {
    test('the compiled build has no Firebase project in it', () {
      // This is the state the repo ships in. It must never be configured.
      expect(FirebaseConfig.isConfigured, isFalse);
      expect(FirebaseConfig.problem, isNotNull);
    });

    test('placeholders are rejected', () {
      expect(
        FirebaseConfig.validate(
          apiKey: 'PASTE_ME_API_KEY',
          appId: 'PASTE_ME_APP_ID',
          projectId: 'PASTE_ME_PROJECT_ID',
          messagingSenderId: 'PASTE_ME_SENDER_ID',
        ),
        isNotNull,
      );
      expect(
        FirebaseConfig.validate(
          apiKey: '',
          appId: '',
          projectId: '',
          messagingSenderId: '',
        ),
        isNotNull,
      );
    });

    test('a half filled config is rejected', () {
      expect(
        FirebaseConfig.validate(
          apiKey: _realKey,
          appId: _realAppId,
          projectId: _realProject,
          messagingSenderId: 'PASTE_ME_SENDER_ID',
        ),
        isNotNull,
      );
    });

    test('a value that only looks roughly right is rejected', () {
      expect(
        FirebaseConfig.validate(
          apiKey: 'not-a-firebase-key',
          appId: _realAppId,
          projectId: _realProject,
          messagingSenderId: _realSender,
        ),
        isNotNull,
      );
      expect(
        FirebaseConfig.validate(
          apiKey: _realKey,
          appId: 'some-app',
          projectId: _realProject,
          messagingSenderId: _realSender,
        ),
        isNotNull,
      );
    });

    test('a real looking config passes', () {
      expect(
        FirebaseConfig.validate(
          apiKey: _realKey,
          appId: _realAppId,
          projectId: _realProject,
          messagingSenderId: _realSender,
        ),
        isNull,
      );
    });
  });

  group('no raw backend errors reach the screen', () {
    test('a Firebase key error becomes a sentence about this phone', () {
      final message = friendlyMessage(
        Exception(
          'An internal error has occurred. [ API key not valid. '
          'Please pass a valid API key. ]',
        ),
      );
      expect(message, contains('this phone'));
      expect(message.toLowerCase(), isNot(contains('api key')));
      expect(message.toLowerCase(), isNot(contains('internal error')));
    });

    test('a connection problem reads as a connection problem', () {
      final message = friendlyMessage(Exception('network-request-failed'));
      expect(message, contains('connection'));
    });

    test('a message the app wrote itself is left alone', () {
      expect(
        friendlyMessage(BackendException('That number looks too short.')),
        'That number looks too short.',
      );
    });
  });

  test('a Firebase build that cannot sign in falls back to this device',
      () async {
    final store = MemoryKeyValueStore();
    final controller = AppController(
      backend: _BrokenFirebase(store),
      settingsStore: SettingsStore(store),
      location: FixedLocationService(),
      launcher: RecordingLinkLauncher(),
      clock: () => DateTime(2026, 12, 6, 14, 18),
      localFallback: () => LocalBackend(store),
    );

    await controller.requestCode('201140014510');

    expect(controller.backend.mode, BackendMode.local);
    expect(controller.step, OnboardingStep.code);
    expect(controller.errorMessage, isNull);
  });

  test('without a config the app runs on this device', () async {
    final backend = await resolveBackend(MemoryKeyValueStore());
    expect(backend.mode, BackendMode.local);
    expect(backend.modeLabel, 'This device');
  });
}
