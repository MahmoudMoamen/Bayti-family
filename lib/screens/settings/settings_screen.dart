import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../data/backend.dart';
import '../../services/location_service.dart';
import '../../state/app_controller.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_button.dart';
import '../../widgets/member_avatar.dart';
import '../../widgets/section_header.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final me = controller.me;
    final family = controller.family;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 130),
        children: [
          Text('Settings', style: AppText.displaySmall),
          const SizedBox(height: 18),
          GestureDetector(
            onTap: () => _editProfile(context),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  if (me != null) MemberAvatar(member: me, size: 50),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          me?.name ?? 'You',
                          style: AppText.bodyMedium.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '+${controller.profile?.phone ?? ''} · ${controller.modeLabel}',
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
          ),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Family'),
          const SizedBox(height: 10),
          _Card(
            children: [
              _Row(
                icon: Icons.groups_2_outlined,
                title: 'Family name',
                value: family?.name ?? '',
                onTap: () => _renameFamily(context),
              ),
              _Row(
                icon: Icons.vpn_key_outlined,
                title: 'Invite code',
                value: family?.inviteCode ?? '',
                trailing: Icons.copy_rounded,
                onTap: () => controller.setTab(1),
              ),
              _Row(
                icon: Icons.home_outlined,
                title: 'Home',
                value: family?.hasHome ?? false
                    ? family!.homeLabel
                    : 'Not set yet',
                onTap: () => _editHome(context),
              ),
              _Row(
                icon: Icons.people_outline_rounded,
                title: 'Members',
                value: '${controller.members.length}',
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
                title: 'WhatsApp handoff',
                subtitle: 'Open WhatsApp with the SOS text for each member',
                toggle: controller.settings.whatsappHandoff,
                onToggle: controller.setWhatsappHandoff,
              ),
              _Row(
                icon: Icons.emergency_outlined,
                title: 'SOS reaches',
                value: '${controller.others.length} members',
              ),
              _Row(
                icon: Icons.battery_alert,
                title: 'Low battery warning',
                value: '${controller.settings.lowBatteryThreshold}%',
                onTap: () => _pickThreshold(context),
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
                subtitle: controller.locationWatching
                    ? 'Live · GPS on'
                    : 'Paused · family sees you as offline',
                toggle: controller.settings.shareLocation,
                onToggle: controller.setShareLocation,
              ),
              _Row(
                icon: Icons.schedule_rounded,
                title: 'Update frequency',
                value: _frequencyLabel(controller.settings.updateIntervalSeconds),
                onTap: () => _pickFrequency(context),
              ),
              _Row(
                icon: Icons.gps_fixed_rounded,
                title: 'GPS access',
                value: _accessLabel(controller.locationAccess),
                onTap: controller.locationAccess == LocationAccess.denied ||
                        controller.locationAccess ==
                            LocationAccess.deniedForever
                    ? controller.location.openSettings
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Backend'),
          const SizedBox(height: 10),
          _Card(
            children: [
              _Row(
                icon: Icons.cloud_outlined,
                title: 'Mode',
                subtitle: controller.backend.mode == BackendMode.firebase
                    ? 'Phone sign-in and Firestore are configured'
                    : 'Everything is saved on this phone. Syncing across phones '
                        'needs Firebase (docs/SETUP.md).',
                value: controller.modeLabel,
              ),
              _Row(
                icon: Icons.map_outlined,
                title: 'Map data',
                value: '© OpenStreetMap',
              ),
              const _Row(
                icon: Icons.info_outline_rounded,
                title: 'Version',
                value: '2.0.0',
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
                onTap: controller.signOut,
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

  String _frequencyLabel(int seconds) {
    if (seconds < 60) return 'Every $seconds s';
    final minutes = seconds ~/ 60;
    return 'Every $minutes min';
  }

  String _accessLabel(LocationAccess access) {
    switch (access) {
      case LocationAccess.granted:
        return 'Allowed';
      case LocationAccess.denied:
        return 'Blocked · tap to fix';
      case LocationAccess.deniedForever:
        return 'Blocked · tap to fix';
      case LocationAccess.serviceDisabled:
        return 'Location is off';
      case LocationAccess.unsupported:
        return 'Not available here';
    }
  }

  Future<void> _editProfile(BuildContext context) async {
    final controller = AppScope.of(context);
    final nameController =
        TextEditingController(text: controller.profile?.name ?? '');
    var color = controller.profile?.colorValue ?? 0xFF1F6F5C;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 26),
            decoration: const BoxDecoration(
              color: AppColors.canvas,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your name and colour', style: AppText.title),
                const SizedBox(height: 14),
                Container(
                  height: 54,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.line),
                  ),
                  alignment: Alignment.center,
                  child: TextField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.words,
                    style: AppText.bodyMedium.copyWith(fontSize: 16),
                    decoration: const InputDecoration(hintText: 'Your name'),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    for (final value in kAvatarColors)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: GestureDetector(
                          onTap: () => setSheetState(() => color = value),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: Color(value),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: color == value
                                    ? AppColors.ink
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Save',
                  height: 50,
                  onPressed: () async {
                    await controller.updateProfile(
                      name: nameController.text,
                      colorValue: color,
                    );
                    if (context.mounted) Navigator.of(context).pop();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _renameFamily(BuildContext context) async {
    final controller = AppScope.of(context);
    final nameController =
        TextEditingController(text: controller.family?.name ?? '');
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Family name'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Family name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await controller.renameFamily(nameController.text);
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _editHome(BuildContext context) async {
    final controller = AppScope.of(context);
    final family = controller.family;
    if (family == null) return;
    var radius = family.homeRadiusMeters;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 26),
          decoration: const BoxDecoration(
            color: AppColors.canvas,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Home and geofence', style: AppText.title),
              const SizedBox(height: 8),
              Text(
                'Standing at home? Set it from this phone so everyone is measured from the right place.',
                style: AppText.caption.copyWith(fontSize: 12.5),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    'Radius',
                    style: AppText.small.copyWith(fontSize: 13),
                  ),
                  const Spacer(),
                  Text(
                    '${radius.round()} m',
                    style: AppText.bodyMedium.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Slider(
                value: radius,
                min: 100,
                max: 2000,
                divisions: 19,
                activeColor: AppColors.primary,
                onChanged: (value) => setSheetState(() => radius = value),
                onChangeEnd: controller.setHomeRadius,
              ),
              const SizedBox(height: 8),
              PrimaryButton(
                label: 'Set home to where I am',
                height: 50,
                onPressed: () async {
                  final ok = await controller.setHomeToCurrentPosition();
                  if (ok && context.mounted) Navigator.of(context).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickThreshold(BuildContext context) async {
    final controller = AppScope.of(context);
    await showDialog<void>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Low battery warning'),
        children: [
          for (final value in <int>[10, 15, 20, 30])
            SimpleDialogOption(
              onPressed: () {
                controller.setLowBatteryThreshold(value);
                Navigator.of(context).pop();
              },
              child: Text('$value%'),
            ),
        ],
      ),
    );
  }

  Future<void> _pickFrequency(BuildContext context) async {
    final controller = AppScope.of(context);
    const options = <int>[15, 30, 60, 300];
    await showDialog<void>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Update frequency'),
        children: [
          for (final value in options)
            SimpleDialogOption(
              onPressed: () {
                controller.setUpdateInterval(value);
                Navigator.of(context).pop();
              },
              child: Text(_frequencyLabel(value)),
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
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? value;
  final IconData? trailing;
  final bool? toggle;
  final ValueChanged<bool>? onToggle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
      onTap: onTap,
      child: Padding(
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
              Flexible(
                child: Text(
                  value!,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(
                    fontSize: 12.5,
                    color: AppColors.muted,
                  ),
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
      ),
      ),
    );
  }
}
