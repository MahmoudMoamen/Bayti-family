import 'dart:io';

import 'package:bayti_family/app.dart';
import 'package:bayti_family/state/app_state.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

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

void phoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 141, bottom: 102);
  tester.view.viewPadding = const FakeViewPadding(top: 141, bottom: 102);
  addTearDown(tester.view.reset);
}

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 450));
  await tester.pump(const Duration(milliseconds: 450));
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

  testWidgets('onboarding goes phone -> code -> profile -> family -> map',
      (tester) async {
    phoneViewport(tester);
    final state = AppState.demo(onboarded: false);
    await tester.pumpWidget(BaytiApp(initialState: state));
    await settle(tester);

    expect(find.text('Send code'), findsOneWidget);
    await tester.tap(find.text('Send code'));
    await settle(tester);
    expect(find.text('Enter the code'), findsOneWidget);

    await tester.tap(find.text('Use demo code'));
    await tester.pump();
    await tester.tap(find.text('Verify'));
    await settle(tester);
    expect(find.text('What should we\ncall you?'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(find.text('Set up your\nfamily'), findsOneWidget);

    await tester.tap(find.text('Create family'));
    await settle(tester);
    expect(find.text('Family now'), findsOneWidget);
    expect(state.onboarded, isTrue);
  });

  testWidgets('family list splits at home and out', (tester) async {
    phoneViewport(tester);
    final state = AppState.demo()..setTab(1);
    await tester.pumpWidget(BaytiApp(initialState: state));
    await settle(tester);

    expect(find.text('AT HOME · 3'), findsOneWidget);
    expect(find.text('OUT · 2'), findsOneWidget);
    expect(find.text('Nadia Moamen'), findsOneWidget);
    expect(find.text('Omar Moamen'), findsOneWidget);
  });

  testWidgets('SOS counts down, then reports one delivery per member',
      (tester) async {
    phoneViewport(tester);
    final state = AppState.demo();
    await tester.pumpWidget(BaytiApp(initialState: state));
    await settle(tester);

    await tester.tap(find.text('SOS'));
    await settle(tester);
    expect(find.text('Emergency alert'), findsOneWidget);

    await tester.tap(find.text('SOS'));
    await tester.pump();
    expect(state.sosPhase, SosPhase.countdown);

    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }

    expect(state.sosPhase, SosPhase.sent);
    expect(state.deliveries.length, 4);
    expect(find.text('Alert sent'), findsOneWidget);
    expect(find.text('Delivered'), findsNWidgets(4));
  });

  testWidgets('filter chip narrows the map to members who are out',
      (tester) async {
    phoneViewport(tester);
    final state = AppState.demo();
    await tester.pumpWidget(BaytiApp(initialState: state));
    await settle(tester);

    await tester.tap(find.text('Out').first);
    await settle(tester);
    expect(state.visibleMembers.length, 2);
  });
}
