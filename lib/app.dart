import 'package:material_ui/material_ui.dart';

import 'screens/onboarding/phone_screen.dart';
import 'screens/shell/home_shell.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

/// Root widget: owns the app state and swaps between onboarding and the
/// signed-in shell.
class BaytiApp extends StatefulWidget {
  const BaytiApp({super.key, this.initialState});

  /// Injected in tests so a screen can be rendered at a known stage.
  final AppState? initialState;

  @override
  State<BaytiApp> createState() => _BaytiAppState();
}

class _BaytiAppState extends State<BaytiApp> {
  late final AppState _state = widget.initialState ?? AppState.demo();

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: _state,
      child: MaterialApp(
        title: 'Bayti',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const RootRouter(),
      ),
    );
  }
}

class RootRouter extends StatelessWidget {
  const RootRouter({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      switchInCurve: Curves.easeOutCubic,
      child: state.onboarded
          ? const HomeShell(key: ValueKey('shell'))
          : const PhoneScreen(key: ValueKey('phone')),
    );
  }
}

/// Makes [AppState] available to the tree and rebuilds dependents on change.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in the widget tree');
    return scope!.notifier!;
  }
}
