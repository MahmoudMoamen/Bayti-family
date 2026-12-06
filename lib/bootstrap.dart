import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';

import 'data/backend.dart';
import 'data/firebase_backend.dart';
import 'data/firebase_config.dart';
import 'data/key_value_store.dart';
import 'data/local_backend.dart';
import 'services/app_settings.dart';
import 'services/link_launcher.dart';
import 'services/location_service.dart';
import 'state/app_controller.dart';

/// Everything the app needs at runtime, created once in `main()`.
class AppDeps {
  AppDeps({
    required this.backend,
    required this.store,
    required this.location,
    required this.launcher,
    this.tiles,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;

  final BaytiBackend backend;
  final KeyValueStore store;
  final LocationService location;
  final LinkLauncher launcher;

  /// Map tiles. Null means the real OpenStreetMap tiles.
  final TileProvider? tiles;
  final DateTime Function() clock;
}

/// Picks the backend: Firebase when a project is configured, local otherwise.
Future<BaytiBackend> resolveBackend(KeyValueStore store) async {
  if (FirebaseConfig.isConfigured) {
    final firebase = FirebaseBackend();
    try {
      await firebase.init();
      return firebase;
    } on Object catch (error) {
      debugPrint('Firebase could not start, using this device only: $error');
    }
  }
  final local = LocalBackend(store);
  await local.init();
  return local;
}

Future<AppDeps> createDeps() async {
  final store = await PreferencesKeyValueStore.open();
  final backend = await resolveBackend(store);
  return AppDeps(
    backend: backend,
    store: store,
    location: GeolocatorLocationService(),
    launcher: const UrlLinkLauncher(),
  );
}

AppController controllerFor(AppDeps deps) {
  return AppController(
    backend: deps.backend,
    settingsStore: SettingsStore(deps.store),
    location: deps.location,
    launcher: deps.launcher,
  );
}
