import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../theme/app_colors.dart';
import '../activity/activity_screen.dart';
import '../family/family_screen.dart';
import '../map/map_screen.dart';
import '../settings/settings_screen.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: state.tabIndex,
        children: const [
          MapScreen(),
          FamilyScreen(),
          ActivityScreen(),
          SettingsScreen(),
        ],
      ),
      bottomNavigationBar: _NavBar(
        index: state.tabIndex,
        onChanged: state.setTab,
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  static const List<_NavItem> _items = <_NavItem>[
    _NavItem('Map', Icons.map_outlined, Icons.map_rounded),
    _NavItem('Family', Icons.people_outline_rounded, Icons.people_rounded),
    _NavItem('Activity', Icons.notifications_none_rounded, Icons.notifications_rounded),
    _NavItem('Settings', Icons.tune_rounded, Icons.tune_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
        child: Container(
          height: 66,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.line),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.08),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => onChanged(i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            i == index
                                ? _items[i].activeIcon
                                : _items[i].icon,
                            size: 21,
                            color: i == index
                                ? AppColors.primary
                                : AppColors.faint,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _items[i].label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.1,
                              color: i == index
                                  ? AppColors.primary
                                  : AppColors.faint,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem(this.label, this.icon, this.activeIcon);

  final String label;
  final IconData icon;
  final IconData activeIcon;
}
