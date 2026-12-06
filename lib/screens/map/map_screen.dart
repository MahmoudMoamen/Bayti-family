import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../models/family_member.dart';
import '../../state/app_controller.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_button.dart';
import '../../widgets/bayti_map.dart';
import '../../widgets/member_avatar.dart';
import '../../widgets/member_row.dart';
import '../../widgets/sos_button.dart';
import '../../widgets/status_pill.dart';
import '../family/member_detail_screen.dart';
import '../sos/sos_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key, this.tiles});

  final TileProvider? tiles;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _map = MapController();

  void _openMember(AppController controller, FamilyMember member) {
    controller.selectMember(member.id);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MemberDetailScreen(memberId: member.id),
      ),
    );
  }

  void _recenter(AppController controller) {
    final me = controller.me;
    if (me?.lat == null || me?.lon == null) return;
    try {
      _map.move(LatLng(me!.lat!, me.lon!), 15);
    } on Object {
      // Map not attached yet; nothing to recenter.
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final family = controller.family;
    final double top = MediaQuery.of(context).padding.top;
    if (family == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Stack(
      children: [
        Positioned.fill(
          child: BaytiMap(
            family: family,
            members: controller.members,
            selectedId: controller.focusedMember?.id,
            mapController: _map,
            tileProvider: widget.tiles,
            onSelect: (member) => _openMember(controller, member),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: top + 200,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.canvas.withValues(alpha: 0.94),
                    AppColors.canvas.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          height: 260,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    AppColors.canvas.withValues(alpha: 0.85),
                    AppColors.canvas.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: top + 8,
          left: 18,
          right: 18,
          child: _FamilyHeader(controller: controller),
        ),
        Positioned(
          right: 16,
          top: top + 100,
          child: Column(
            children: [
              _MapControlButton(
                icon: Icons.my_location_rounded,
                onTap: () => _recenter(controller),
              ),
              const SizedBox(height: 10),
              _MapControlButton(
                icon: Icons.home_outlined,
                onTap: () {
                  final family = controller.family;
                  if (family == null || !family.hasHome) return;
                  try {
                    _map.move(
                      LatLng(family.homeLat!, family.homeLon!),
                      14.5,
                    );
                  } on Object {
                    // Not attached yet.
                  }
                },
              ),
            ],
          ),
        ),
        Positioned(
          left: 18,
          right: 18,
          bottom: 116,
          child: _NowSheet(
            controller: controller,
            onOpenMember: (member) => _openMember(controller, member),
          ),
        ),
        Positioned(
          right: 10,
          bottom: 340,
          child: SosButton(
            size: 56,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SosScreen()),
            ),
          ),
        ),
      ],
    );
  }
}

class _FamilyHeader extends StatelessWidget {
  const _FamilyHeader({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final family = controller.family;
    final preview = controller.members.take(3).toList();
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.08),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            width: preview.isEmpty ? 0 : 34 + 22.0 * (preview.length - 1),
            height: 34,
            child: Stack(
              children: [
                for (var i = 0; i < preview.length; i++)
                  Positioned(
                    left: i * 22.0,
                    child: MemberAvatar(member: preview[i], size: 34),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  family?.name ?? 'Your family',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.subtitle.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: controller.locationWatching
                            ? AppColors.ok
                            : AppColors.faint,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      controller.locationWatching
                          ? '${controller.homeCount} home · ${controller.outCount} out'
                          : 'Location paused',
                      style: AppText.caption.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => controller.setTab(2),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.canvas,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.line),
              ),
              child: Stack(
                children: [
                  const Center(
                    child: Icon(
                      Icons.notifications_none_rounded,
                      size: 19,
                      color: AppColors.inkSoft,
                    ),
                  ),
                  if (controller.incomingAlert != null)
                    Positioned(
                      right: 9,
                      top: 9,
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shadowColor: AppColors.ink.withValues(alpha: 0.2),
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, size: 19, color: AppColors.inkSoft),
        ),
      ),
    );
  }
}

class _NowSheet extends StatelessWidget {
  const _NowSheet({required this.controller, required this.onOpenMember});

  final AppController controller;
  final ValueChanged<FamilyMember> onOpenMember;

  @override
  Widget build(BuildContext context) {
    final visible = controller.visibleMembers;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.lineSoft),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.1),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.line,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                'Family now',
                style: AppText.subtitle.copyWith(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: controller.locationWatching
                      ? AppColors.okSoft
                      : AppColors.lineSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: controller.locationWatching
                            ? AppColors.ok
                            : AppColors.faint,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      controller.locationWatching ? 'Live' : 'Paused',
                      style: AppText.micro.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: controller.locationWatching
                            ? AppColors.ok
                            : AppColors.faint,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
            children: [
              ChipPill(
                label: 'Everyone',
                selected: controller.filter == MapFilter.everyone,
                onTap: () => controller.setFilter(MapFilter.everyone),
              ),
              const SizedBox(width: 8),
              ChipPill(
                label: 'At home',
                selected: controller.filter == MapFilter.home,
                onTap: () => controller.setFilter(MapFilter.home),
              ),
              const SizedBox(width: 8),
              ChipPill(
                label: 'Out',
                selected: controller.filter == MapFilter.out,
                onTap: () => controller.setFilter(MapFilter.out),
              ),
            ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 104,
            child: visible.isEmpty
                ? Center(
                    child: Text(
                      'Nobody in this group right now',
                      style: AppText.caption,
                    ),
                  )
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.zero,
                    itemCount: visible.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final member = visible[index];
                      return _MemberCard(
                        member: member,
                        selected: member.id == controller.focusedMember?.id,
                        lowThreshold: controller.settings.lowBatteryThreshold,
                        onTap: () => onOpenMember(member),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({
    required this.member,
    required this.selected,
    required this.onTap,
    required this.lowThreshold,
  });

  final FamilyMember member;
  final bool selected;
  final VoidCallback onTap;
  final int lowThreshold;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 174,
      child: Material(
        color: selected ? AppColors.primaryFaint : AppColors.canvas,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected
                    ? AppColors.primary.withValues(alpha: 0.45)
                    : AppColors.line,
                width: selected ? 1.4 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    MemberAvatar(member: member, size: 30, ring: false),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        member.firstName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodyMedium.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  member.placeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(fontSize: 11.5),
                ),
                const Spacer(),
                Row(
                  children: [
                    StatusPill.forMember(member, compact: true),
                    const Spacer(),
                    BatteryTag(
                      battery: member.battery,
                      compact: true,
                      lowThreshold: lowThreshold,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
