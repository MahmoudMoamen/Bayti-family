// Renders the app's screens to PNGs in ./screenshots.
//
//   flutter test test/screenshots_test.dart
//
// The map uses an offline tile provider, so the shots are deterministic and
// need no network.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bayti_family/app.dart';
import 'package:bayti_family/screens/family/member_detail_screen.dart';
import 'package:bayti_family/screens/onboarding/family_setup_screen.dart';
import 'package:bayti_family/screens/onboarding/otp_screen.dart';
import 'package:bayti_family/screens/onboarding/phone_screen.dart';
import 'package:bayti_family/screens/onboarding/profile_screen.dart';
import 'package:bayti_family/screens/shell/home_shell.dart';
import 'package:bayti_family/screens/sos/sos_screen.dart';
import 'package:bayti_family/state/app_controller.dart';
import 'package:bayti_family/theme/app_theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';

const double _w = 390;
const double _h = 844;
const double _dpr = 3;

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final bytes = File(path).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

String _materialIconsPath() {
  final root = Platform.environment['FLUTTER_ROOT'] ?? '';
  return '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
}

void main() {
  setUpAll(() async {
    await _loadFont('Inter', const [
      'assets/fonts/Inter-Regular.ttf',
      'assets/fonts/Inter-Medium.ttf',
      'assets/fonts/Inter-SemiBold.ttf',
      'assets/fonts/Inter-Bold.ttf',
      'assets/fonts/Inter-ExtraBold.ttf',
    ]);
    await _loadFont('MaterialIcons', [_materialIconsPath()]);
  });

  Directory('screenshots').createSync(recursive: true);

  Future<void> shoot(
    WidgetTester tester,
    String name, {
    required AppController controller,
    required Widget child,
    Future<void> Function(WidgetTester tester)? beforeShot,
  }) async {
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);

    tester.view.physicalSize = const Size(_w * _dpr, _h * _dpr);
    tester.view.devicePixelRatio = _dpr;
    tester.view.padding = const FakeViewPadding(top: 141, bottom: 102);
    tester.view.viewPadding = const FakeViewPadding(top: 141, bottom: 102);
    addTearDown(tester.view.reset);

    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: AppScope(
          controller: controller,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            home: child,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    if (beforeShot != null) {
      await beforeShot(tester);
    }

    // Nothing may render in the fallback text style: a Text outside a
    // Material/Scaffold inherits WidgetsApp's monospace error style and paints
    // as solid boxes in the PNGs.
    final stray = <String>[];
    for (final element in tester.elementList(find.byType(Text))) {
      final text = element.widget as Text;
      final resolved = DefaultTextStyle.of(element).style.merge(text.style);
      if (resolved.fontFamily != 'Inter') {
        stray.add('${text.data ?? text.textSpan?.toPlainText()} -> ${resolved.fontFamily}');
      }
    }
    expect(stray, isEmpty, reason: 'Text outside an Inter style: $stray');

    final boundary =
        key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    Uint8List? png;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: _dpr);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      png = data!.buffer.asUint8List();
    });
    File('screenshots/$name.png').writeAsBytesSync(png!);
  }

  testWidgets('01 phone', (tester) async {
    final harness = Harness();
    final controller = await harness.boot();
    await shoot(
      tester,
      '01_onboarding_phone',
      controller: controller,
      child: const PhoneScreen(),
    );
  });

  testWidgets('02 code', (tester) async {
    final harness = Harness();
    final controller = await harness.boot();
    await controller.requestCode('201140014510');
    await shoot(
      tester,
      '02_onboarding_code',
      controller: controller,
      child: const OtpScreen(),
      beforeShot: (tester) async {
        await tester.enterText(find.byType(TextField).first, '1234');
        await tester.pump();
      },
    );
  });

  testWidgets('03 profile', (tester) async {
    final harness = Harness();
    final controller = await harness.boot();
    await controller.requestCode('201140014510');
    await controller.confirmCode('123456');
    await shoot(
      tester,
      '03_profile',
      controller: controller,
      child: const ProfileScreen(),
      beforeShot: (tester) async {
        await tester.enterText(find.byType(TextField).first, 'Mahmoud Moamen');
        await tester.pump();
      },
    );
  });

  testWidgets('04 family setup', (tester) async {
    final harness = Harness();
    final controller = await harness.boot();
    await controller.requestCode('201140014510');
    await controller.confirmCode('123456');
    await controller.completeProfile(name: 'Mahmoud Moamen', colorValue: 0xFF1F6F5C);
    await shoot(
      tester,
      '04_family_setup',
      controller: controller,
      child: const FamilySetupScreen(),
    );
  });

  testWidgets('05 map', (tester) async {
    final harness = Harness();
    final controller = await harness.signUp();
    await shoot(
      tester,
      '05_map',
      controller: controller,
      child: HomeShell(tiles: OfflineTileProvider()),
    );
  });

  testWidgets('06 family', (tester) async {
    final harness = Harness();
    final controller = await harness.signUp();
    controller.setTab(1);
    await shoot(
      tester,
      '06_family',
      controller: controller,
      child: HomeShell(tiles: OfflineTileProvider()),
    );
  });

  testWidgets('07 member detail', (tester) async {
    final harness = Harness();
    final controller = await harness.signUp();
    final me = controller.me!;
    await shoot(
      tester,
      '07_member_detail',
      controller: controller,
      child: MemberDetailScreen(
        memberId: me.id,
        tiles: OfflineTileProvider(),
      ),
    );
  });

  testWidgets('08 activity', (tester) async {
    final harness = Harness();
    final controller = await harness.signUp();
    controller.setTab(2);
    await shoot(
      tester,
      '08_activity',
      controller: controller,
      child: HomeShell(tiles: OfflineTileProvider()),
    );
  });

  testWidgets('09 settings', (tester) async {
    final harness = Harness();
    final controller = await harness.signUp();
    controller.setTab(3);
    await shoot(
      tester,
      '09_settings',
      controller: controller,
      child: HomeShell(tiles: OfflineTileProvider()),
    );
  });

  testWidgets('10 sos countdown', (tester) async {
    final harness = Harness();
    final controller = await harness.signUp(countdownSeconds: 8);
    await shoot(
      tester,
      '10_sos_countdown',
      controller: controller,
      child: const SosScreen(),
      beforeShot: (tester) async {
        controller.startSos();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
      },
    );
    controller.cancelSos();
    await tester.pump();
  });

  testWidgets('11 sos sent', (tester) async {
    final harness = Harness();
    final controller = await harness.signUp();
    await shoot(
      tester,
      '11_sos_sent',
      controller: controller,
      child: const SosScreen(),
      beforeShot: (tester) async {
        controller.startSos();
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(seconds: 1));
        }
        await tester.pump(const Duration(milliseconds: 300));
      },
    );
    controller.cancelSos();
    await tester.pump();
  });
}
