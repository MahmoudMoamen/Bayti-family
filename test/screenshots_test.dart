// Renders the app's key screens to PNGs in ./screenshots.
//
//   flutter test test/screenshots_test.dart
//
// Handy for design review and for keeping a visual record of the UI.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bayti_family/app.dart';
import 'package:bayti_family/screens/family/member_detail_screen.dart';
import 'package:bayti_family/screens/onboarding/otp_screen.dart';
import 'package:bayti_family/screens/onboarding/phone_screen.dart';
import 'package:bayti_family/screens/shell/home_shell.dart';
import 'package:bayti_family/screens/sos/sos_screen.dart';
import 'package:bayti_family/state/app_state.dart';
import 'package:bayti_family/theme/app_theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null && root.isNotEmpty) {
    return '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
  }
  // flutter_tester lives in <flutter>/bin/cache/artifacts/engine/<platform>/
  final engine = File(Platform.resolvedExecutable).parent;
  final flutterRoot = engine.parent.parent.parent.parent;
  return '${flutterRoot.path}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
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
    required Widget child,
    required AppState state,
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
          state: state,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            home: child,
          ),
        ),
      ),
    );

    await tester.runAsync(() async {
      await precacheImage(
        const AssetImage('assets/images/map_cairo.jpg'),
        tester.element(find.byType(MaterialApp)),
      );
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    if (beforeShot != null) {
      await beforeShot(tester);
    }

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

  testWidgets('01 onboarding phone', (tester) async {
    await shoot(
      tester,
      '01_onboarding_phone',
      state: AppState.demo(onboarded: false),
      child: const PhoneScreen(),
    );
  });

  testWidgets('02 onboarding code', (tester) async {
    final state = AppState.demo(onboarded: false)..setPendingPhone('100 123 4567');
    await shoot(
      tester,
      '02_onboarding_code',
      state: state,
      child: const OtpScreen(),
      beforeShot: (tester) async {
        await tester.enterText(find.byType(TextField), '1234');
        await tester.pump();
      },
    );
  });

  testWidgets('03 map', (tester) async {
    await shoot(
      tester,
      '03_map',
      state: AppState.demo(),
      child: const HomeShell(),
    );
  });

  testWidgets('04 family', (tester) async {
    final state = AppState.demo()..setTab(1);
    await shoot(tester, '04_family', state: state, child: const HomeShell());
  });

  testWidgets('05 member detail', (tester) async {
    await shoot(
      tester,
      '05_member_detail',
      state: AppState.demo(),
      child: const MemberDetailScreen(memberId: 'karim'),
    );
  });

  testWidgets('06 sos countdown', (tester) async {
    final state = AppState.demo();
    await shoot(
      tester,
      '06_sos_countdown',
      state: state,
      child: const SosScreen(),
      beforeShot: (tester) async {
        state.startSos();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
      },
    );
    state.cancelSos();
    await tester.pump();
  });

  testWidgets('07 sos sent', (tester) async {
    final state = AppState.demo()..debugCompleteSos();
    await shoot(
      tester,
      '07_sos_sent',
      state: state,
      child: const SosScreen(),
    );
  });

  testWidgets('08 activity', (tester) async {
    final state = AppState.demo()..setTab(2);
    await shoot(tester, '08_activity', state: state, child: const HomeShell());
  });

  testWidgets('09 settings', (tester) async {
    final state = AppState.demo()..setTab(3);
    await shoot(tester, '09_settings', state: state, child: const HomeShell());
  });
}
