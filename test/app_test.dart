import 'package:bayti_family/app.dart';
import 'package:bayti_family/models/family_member.dart';
import 'package:bayti_family/models/sos_alert.dart';
import 'package:bayti_family/services/geofence.dart';
import 'package:bayti_family/services/location_service.dart';
import 'package:bayti_family/state/app_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';

void main() {
  group('geofence', () {
    final now = DateTime(2026, 12, 6, 14, 18);

    MemberStatus statusFor({
      double latOffset = 0,
      bool sharing = true,
      double speedKmh = 0,
      Duration age = Duration.zero,
    }) {
      return statusFrom(
        sharing: sharing,
        lat: kHomeLat + latOffset,
        lon: kHomeLon,
        fixAt: now.subtract(age),
        homeLat: kHomeLat,
        homeLon: kHomeLon,
        homeRadiusMeters: 300,
        speedKmh: speedKmh,
        now: now,
      );
    }

    test('inside the radius counts as home', () {
      expect(statusFor(), MemberStatus.home);
    });

    test('a kilometre away counts as away', () {
      expect(statusFor(latOffset: 0.01), MemberStatus.away);
    });

    test('moving fast outside home counts as moving', () {
      expect(statusFor(latOffset: 0.01, speedKmh: 30), MemberStatus.moving);
    });

    test('a stale fix counts as offline', () {
      expect(statusFor(age: const Duration(minutes: 30)), MemberStatus.offline);
    });

    test('paused sharing counts as offline', () {
      expect(statusFor(sharing: false), MemberStatus.offline);
    });

    test('place labels describe the distance to home', () {
      expect(
        placeLabel(
          lat: kHomeLat,
          lon: kHomeLon,
          homeLat: kHomeLat,
          homeLon: kHomeLon,
          homeLabel: 'Home',
          homeRadiusMeters: 300,
        ),
        'Home',
      );
      expect(
        placeLabel(
          lat: kHomeLat + 0.005,
          lon: kHomeLon,
          homeLat: kHomeLat,
          homeLon: kHomeLon,
          homeLabel: 'Home',
          homeRadiusMeters: 300,
        ),
        contains('m from home'),
      );
    });
  });

  group('onboarding', () {
    test('sign-up survives a restart', () async {
      final harness = Harness();
      final controller = await harness.signUp();

      expect(controller.phase, AppPhase.ready);
      expect(controller.family?.name, 'Moamen family');
      expect(controller.profile?.name, 'Mahmoud Moamen');
      final code = controller.family!.inviteCode;

      // Same storage, fresh backend: the app was killed and reopened.
      final restarted = await harness.boot();
      expect(restarted.phase, AppPhase.ready);
      expect(restarted.family?.name, 'Moamen family');
      expect(restarted.family?.inviteCode, code);
      expect(restarted.profile?.name, 'Mahmoud Moamen');
      expect(restarted.me?.isMe, isTrue);
      expect(restarted.members.length, 1);
    });

    test('joining with an invite code adds you to the family', () async {
      final harness = Harness();
      final owner = await harness.signUp();
      final code = owner.family!.inviteCode;
      await owner.signOut();

      final joiner = await harness.boot();
      await joiner.requestCode('201001234567');
      await joiner.confirmCode('123456');
      await joiner.completeProfile(name: 'Nadia Moamen', colorValue: 0xFFC26B4A);
      await joiner.joinFamily(code);

      expect(joiner.phase, AppPhase.ready);
      expect(joiner.family?.name, 'Moamen family');
      expect(joiner.members.length, 2);
      expect(
        joiner.members.map((member) => member.name),
        containsAll(<String>['Mahmoud Moamen', 'Nadia Moamen']),
      );
    });

    test('a wrong invite code keeps you on the family step', () async {
      final harness = Harness();
      final controller = await harness.boot();
      await controller.requestCode('201140014510');
      await controller.confirmCode('123456');
      await controller.completeProfile(name: 'Mahmoud', colorValue: 0xFF1F6F5C);

      await controller.joinFamily('BAYTI-NOPE');

      expect(controller.phase, AppPhase.onboarding);
      expect(controller.step, OnboardingStep.family);
      expect(controller.errorMessage, contains('No family found'));
    });

    test('editing your name and colour changes what the family sees',
        () async {
      final harness = Harness();
      final controller = await harness.signUp();

      await controller.updateProfile(
        name: 'Mahmoud M.',
        colorValue: 0xFF2F6FA8,
      );
      await Future<void>.delayed(Duration.zero);

      expect(controller.me?.name, 'Mahmoud M.');
      expect(controller.me?.colorValue, 0xFF2F6FA8);

      final restarted = await harness.boot();
      expect(restarted.me?.name, 'Mahmoud M.');
      expect(restarted.me?.colorValue, 0xFF2F6FA8);
    });
  });

  group('location', () {
    test('a fix inside the geofence makes me home', () async {
      final harness = Harness();
      final controller = await harness.signUp();
      expect(controller.myStatus, MemberStatus.home);
      expect(controller.homeCount, 1);
    });

    test('moving away flips me to away and logs the departure', () async {
      final harness = Harness();
      final controller = await harness.signUp();
      // First fix logged "home".
      harness.location.fix = Fix(
        lat: kHomeLat + 0.02,
        lon: kHomeLon,
        at: harness.now,
      );
      await controller.debugRefreshLocation();
      await Future<void>.delayed(Duration.zero);

      expect(controller.myStatus, MemberStatus.away);
      expect(controller.outCount, 1);
      expect(
        controller.activity.any(
          (event) => event.kind.name == 'left',
        ),
        isTrue,
      );
    });

    test('pausing sharing stops the GPS stream', () async {
      final harness = Harness();
      final controller = await harness.signUp();
      expect(controller.locationWatching, isTrue);

      await controller.setShareLocation(false);

      expect(controller.locationWatching, isFalse);
      expect(controller.settings.shareLocation, isFalse);
      expect(controller.me?.sharing, isFalse);
      expect(controller.me?.status, MemberStatus.offline);
    });
  });

  group('sos', () {
    test('writes one alert with a delivery per member and opens WhatsApp',
        () async {
      final harness = Harness();
      final owner = await harness.signUp();
      final code = owner.family!.inviteCode;
      await owner.signOut();

      final joiner = await harness.boot(countdownSeconds: 1);
      await joiner.requestCode('201001234567');
      await joiner.confirmCode('123456');
      await joiner.completeProfile(name: 'Nadia Moamen', colorValue: 0xFFC26B4A);
      await joiner.joinFamily(code);
      harness.launcher.opened.clear();

      joiner.startSos();
      expect(joiner.sosPhase, SosPhase.countdown);
      await Future<void>.delayed(const Duration(milliseconds: 1300));

      expect(joiner.sosPhase, SosPhase.sent);
      expect(joiner.myAlert, isNotNull);
      expect(joiner.deliveries.length, 1);
      expect(joiner.deliveries.single.memberName, 'Mahmoud Moamen');
      expect(joiner.deliveries.single.status, DeliveryStatus.opened);
      expect(harness.launcher.opened.single.toString(), contains('wa.me'));

      final family = await joiner.backend.loadFamily(joiner.family!.id);
      expect(
        family!.activity.any((event) => event.kind.name == 'sos'),
        isTrue,
      );
    });

    test('cancelling the countdown sends nothing', () async {
      final harness = Harness();
      final controller = await harness.signUp(countdownSeconds: 3);
      controller.startSos();
      await controller.cancelSos();
      expect(controller.sosPhase, SosPhase.idle);
      expect(controller.myAlert, isNull);
    });
  });

  group('settings', () {
    test('frequency and battery threshold are stored and reused', () async {
      final harness = Harness();
      final controller = await harness.signUp();

      await controller.setUpdateInterval(60);
      await controller.setLowBatteryThreshold(30);
      await controller.setWhatsappHandoff(false);

      final restarted = await harness.boot();
      expect(restarted.settings.updateIntervalSeconds, 60);
      expect(restarted.settings.lowBatteryThreshold, 30);
      expect(restarted.settings.whatsappHandoff, isFalse);
    });

    test('setting home from here moves the geofence', () async {
      final harness = Harness();
      final controller = await harness.signUp(radius: 200);
      final moved = Fix(
        lat: kHomeLat + 0.03,
        lon: kHomeLon + 0.01,
        at: harness.now,
      );
      harness.location.fix = moved;

      final ok = await controller.setHomeToCurrentPosition(label: 'Home');
      await Future<void>.delayed(Duration.zero);

      expect(ok, isTrue);
      expect(controller.family?.homeLat, closeTo(moved.lat, 0.000001));
      expect(controller.myStatus, MemberStatus.home);
    });
  });

  testWidgets('the whole journey runs through the real screens',
      (tester) async {
    phoneViewport(tester);
    final harness = Harness();
    final controller = await harness.boot();
    await tester.pumpWidget(
      BaytiApp(controller: controller, tiles: OfflineTileProvider()),
    );
    await settle(tester);
    expect(find.text('Send code'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '100 123 4567');
    await tester.tap(find.text('Send code'));
    await settle(tester);
    expect(find.text('Enter the code'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '123456');
    await settle(tester);
    expect(find.text('What should we\ncall you?'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Mahmoud Moamen');
    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(find.text('Set up your\nfamily'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Moamen family');
    await tester.tap(find.text('Create family'));
    await settle(tester);

    expect(controller.phase, AppPhase.ready);
    expect(find.text('Family now'), findsOneWidget);
    expect(find.text('Moamen family'), findsWidgets);
  });
}
