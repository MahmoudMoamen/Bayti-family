import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../widgets/member_avatar.dart';
import '../../widgets/section_header.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final me = state.me;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 130),
        children: [
          Text('Settings', style: AppText.displaySmall),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                MemberAvatar(member: me, size: 50),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        me.name,
                        style: AppText.bodyMedium.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${me.phone} · ${me.relation}',
                        style: AppText.caption.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryFaint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Edit',
                    style: AppText.micro.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Family'),
          const SizedBox(height: 10),
          _Card(
            children: [
              _Row(
                icon: Icons.groups_2_outlined,
                title: 'Family name',
                value: state.family.name,
              ),
              _Row(
                icon: Icons.vpn_key_outlined,
                title: 'Invite code',
                value: state.family.inviteCode,
                trailing: Icons.copy_rounded,
              ),
              _Row(
                icon: Icons.home_outlined,
                title: 'Home',
                value: state.family.homeLabel,
              ),
              _Row(
                icon: Icons.people_outline_rounded,
                title: 'Members',
                value: '${state.members.length}',
              ),
            ],
          ),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Alerts'),
          const SizedBox(height: 10),
          _Card(
            children: [
              _Row(
                icon: Icons.chat_rounded,
                title: 'WhatsApp alerts',
                subtitle: 'One message per member',
                toggle: state.whatsappAlerts,
                onToggle: state.setWhatsappAlerts,
              ),
              _Row(
                icon: Icons.emergency_outlined,
                title: 'SOS reaches',
                value: '${state.members.length - 1} members',
              ),
              _Row(
                icon: Icons.nightlight_outlined,
                title: 'Quiet hours',
                value: '11:00 PM – 7:00 AM',
              ),
            ],
          ),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Location'),
          const SizedBox(height: 10),
          _Card(
            children: [
              _Row(
                icon: Icons.my_location_rounded,
                title: 'Share my location',
                toggle: state.sharingLocation,
                onToggle: state.setSharingLocation,
              ),
              _Row(
                icon: Icons.schedule_rounded,
                title: 'Update frequency',
                value: 'Every 30 s',
              ),
              _Row(
                icon: Icons.battery_std_rounded,
                title: 'Low battery threshold',
                value: '20%',
              ),
            ],
          ),
          const SizedBox(height: 24),
          const SectionHeader(title: 'About'),
          const SizedBox(height: 10),
          _Card(
            children: [
              _Row(
                icon: Icons.info_outline_rounded,
                title: 'Version',
                value: '1.0.0 (demo)',
              ),
              _Row(
                icon: Icons.map_outlined,
                title: 'Map data',
                value: '© OpenStreetMap',
              ),
            ],
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 52,
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: state.signOut,
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.accent.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    'Sign out',
                    style: AppText.button.copyWith(
                      fontSize: 14.5,
                      color: AppColors.accent,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                indent: 54,
                endIndent: 14,
                color: AppColors.lineSoft,
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    this.subtitle,
    this.value,
    this.trailing,
    this.toggle,
    this.onToggle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? value;
  final IconData? trailing;
  final bool? toggle;
  final ValueChanged<bool>? onToggle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: AppColors.canvas,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: AppColors.inkSoft),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppText.bodyMedium.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.15,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: AppText.caption.copyWith(fontSize: 11.5),
                  ),
                ],
              ],
            ),
          ),
          if (value != null)
            Text(
              value!,
              style: AppText.caption.copyWith(
                fontSize: 12.5,
                color: AppColors.muted,
              ),
            ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            Icon(trailing, size: 15, color: AppColors.faint),
          ],
          if (toggle != null)
            Transform.scale(
              scale: 0.8,
              child: Switch(
                value: toggle!,
                onChanged: onToggle,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
        ],
      ),
    );
  }
}
