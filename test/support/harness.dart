import 'dart:typed_data';

import 'package:bayti_family/data/key_value_store.dart';
import 'package:bayti_family/data/local_backend.dart';
import 'package:bayti_family/services/app_settings.dart';
import 'package:bayti_family/services/link_launcher.dart';
import 'package:bayti_family/services/location_service.dart';
import 'package:bayti_family/state/app_controller.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Home used by every test: Maadi, Cairo.
const double kHomeLat = 29.9602;
const double kHomeLon = 31.2569;

/// A 1x1 transparent PNG, so map tiles never touch the network in tests.
final Uint8List kTransparentPng = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);

class OfflineTileProvider extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(kTransparentPng);
}

/// Drives the real [AppController] against real local storage and a fake GPS.
class Harness {
  Harness._(this.store, this.now);

  factory Harness({
    Map<String, String>? seed,
    DateTime? now,
    Fix? fix,
  }) {
    final harness = Harness._(
      MemoryKeyValueStore(seed),
      now ?? DateTime(2026, 12, 6, 14, 18),
    );
    harness.location.fix = fix ??
        Fix(lat: kHomeLat, lon: kHomeLon, at: harness.now);
    return harness;
  }

  final MemoryKeyValueStore store;
  DateTime now;
  final FixedLocationService location = FixedLocationService();
  final RecordingLinkLauncher launcher = RecordingLinkLauncher();

  /// A fresh backend + controller over the same storage: an app restart.
  Future<AppController> boot({int countdownSeconds = 0}) async {
    final backend = LocalBackend(store);
    await backend.init();
    final controller = AppController(
      backend: backend,
      settingsStore: SettingsStore(store),
      location: location,
      launcher: launcher,
      clock: () => now,
      countdownSeconds: countdownSeconds,
    );
    await controller.bootstrap();
    return controller;
  }

  /// Runs the whole sign-up: phone, code, name, new family.
  Future<AppController> signUp({
    String phone = '201140014510',
    String name = 'Mahmoud Moamen',
    String familyName = 'Moamen family',
    double radius = 300,
    bool createFamily = true,
    int countdownSeconds = 0,
  }) async {
    final controller = await boot(countdownSeconds: countdownSeconds);
    await controller.requestCode(phone);
    await controller.confirmCode('123456');
    await controller.completeProfile(name: name, colorValue: 0xFF1F6F5C);
    if (createFamily) {
      await controller.createFamily(
        name: familyName,
        radiusMeters: radius,
        homeLabel: 'Home',
      );
    }
    return controller;
  }
}

/// Phone-sized viewport for widget tests.
void phoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 141, bottom: 102);
  tester.view.viewPadding = const FakeViewPadding(top: 141, bottom: 102);
  addTearDown(tester.view.reset);
}

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}
