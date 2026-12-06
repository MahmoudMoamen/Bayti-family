import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/onboarding/family_setup_screen.dart';
import 'screens/onboarding/otp_screen.dart';
import 'screens/onboarding/phone_screen.dart';
import 'screens/onboarding/profile_screen.dart';
import 'screens/shell/home_shell.dart';
import 'screens/splash_screen.dart';
import 'state/app_controller.dart';
import 'theme/app_theme.dart';

/// Root widget. Owns the controller and swaps the screen for the current phase.
class BaytiApp extends StatefulWidget {
  const BaytiApp({super.key, required this.controller, this.tiles});

  final AppController controller;
  final TileProvider? tiles;

  @override
  State<BaytiApp> createState() => _BaytiAppState();
}

class _BaytiAppState extends State<BaytiApp> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChange);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChange);
    widget.controller.dispose();
    super.dispose();
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: widget.controller,
      child: MaterialApp(
        title: 'Bayti',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: RootRouter(tiles: widget.tiles),
      ),
    );
  }
}

class RootRouter extends StatelessWidget {
  const RootRouter({super.key, this.tiles});

  final TileProvider? tiles;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final Widget screen;
    switch (controller.phase) {
      case AppPhase.booting:
        screen = const SplashScreen(key: ValueKey('splash'));
      case AppPhase.signedOut:
        screen = const PhoneScreen(key: ValueKey('phone'));
      case AppPhase.onboarding:
        switch (controller.step) {
          case OnboardingStep.phone:
            screen = const PhoneScreen(key: ValueKey('phone'));
          case OnboardingStep.code:
            screen = const OtpScreen(key: ValueKey('code'));
          case OnboardingStep.profile:
            screen = const ProfileScreen(key: ValueKey('profile'));
          case OnboardingStep.family:
            screen = const FamilySetupScreen(key: ValueKey('family'));
        }
      case AppPhase.ready:
        screen = HomeShell(key: const ValueKey('shell'), tiles: tiles);
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      switchInCurve: Curves.easeOutCubic,
      child: screen,
    );
  }
}

/// Makes [AppController] available to the tree and rebuilds dependents.
class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in the widget tree');
    return scope!.notifier!;
  }
}
