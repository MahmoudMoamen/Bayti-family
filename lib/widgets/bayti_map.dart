import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../models/family.dart';
import '../models/family_member.dart';
import '../theme/app_colors.dart';
import 'member_avatar.dart';

/// The family map: real OpenStreetMap tiles, the home geofence and one pin per
/// member with a live position.
class BaytiMap extends StatelessWidget {
  const BaytiMap({
    super.key,
    required this.family,
    required this.members,
    this.selectedId,
    this.onSelect,
    this.tileProvider,
    this.mapController,
    this.showGeofence = true,
    this.showAttribution = true,
    this.initialZoom,
    this.initialCenter,
    this.interactive = true,
    this.onMapTap,
  });

  final Family family;
  final List<FamilyMember> members;
  final String? selectedId;
  final ValueChanged<FamilyMember>? onSelect;
  final TileProvider? tileProvider;
  final MapController? mapController;
  final bool showGeofence;
  final bool showAttribution;
  final double? initialZoom;
  final LatLng? initialCenter;
  final bool interactive;
  final VoidCallback? onMapTap;

  static LatLng? pointFor(FamilyMember member) {
    if (member.lat == null || member.lon == null) return null;
    return LatLng(member.lat!, member.lon!);
  }

  LatLng get _center {
    if (initialCenter != null) return initialCenter!;
    if (family.hasHome) return LatLng(family.homeLat!, family.homeLon!);
    for (final member in members) {
      final point = pointFor(member);
      if (point != null) return point;
    }
    return const LatLng(30.0444, 31.2357);
  }

  @override
  Widget build(BuildContext context) {
    final home = family.hasHome
        ? LatLng(family.homeLat!, family.homeLon!)
        : null;
    return FlutterMap(
      mapController: mapController,
      options: MapOptions(
        initialCenter: _center,
        initialZoom: initialZoom ?? 13.4,
        minZoom: 3,
        maxZoom: 18,
        backgroundColor: AppColors.mapTint,
        interactionOptions: InteractionOptions(
          flags: interactive ? InteractiveFlag.all : InteractiveFlag.none,
        ),
        onTap: onMapTap == null ? null : (_, _) => onMapTap!(),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.bayti.bayti_family',
          tileProvider: tileProvider,
          tileDisplay: const TileDisplay.fadeIn(
            duration: Duration(milliseconds: 120),
          ),
        ),
        if (home != null && showGeofence)
          CircleLayer(
            circles: [
              CircleMarker(
                point: home,
                radius: family.homeRadiusMeters,
                useRadiusInMeter: true,
                color: AppColors.primary.withValues(alpha: 0.10),
                borderColor: AppColors.primary.withValues(alpha: 0.5),
                borderStrokeWidth: 1.6,
              ),
            ],
          ),
        MarkerLayer(
          markers: [
            if (home != null)
              Marker(
                point: home,
                width: 110,
                height: 86,
                alignment: Alignment.topCenter,
                child: _HomePin(
                  count: members.where((member) => member.atHome).length,
                  label: family.homeLabel,
                ),
              ),
            for (final member in members)
              if (pointFor(member) != null && !member.atHome)
                Marker(
                  point: pointFor(member)!,
                  width: 110,
                  height: 86,
                  alignment: Alignment.topCenter,
                  child: MemberPin(
                    member: member,
                    selected: member.id == selectedId,
                    onTap: onSelect == null ? null : () => onSelect!(member),
                  ),
                ),
          ],
        ),
        if (showAttribution)
          Align(
            alignment: Alignment.bottomRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 10, bottom: 4),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  child: Text(
                    '© OpenStreetMap',
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.muted.withValues(alpha: 0.9),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class MemberPin extends StatelessWidget {
  const MemberPin({
    super.key,
    required this.member,
    this.selected = false,
    this.onTap,
  });

  final FamilyMember member;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final double avatarSize = selected ? 50 : 42;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.all(selected ? 3.5 : 2.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? AppColors.primary : Colors.white,
              boxShadow: [
                BoxShadow(
                  color: AppColors.ink.withValues(alpha: 0.18),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: MemberAvatar(member: member, size: avatarSize, ring: false),
          ),
          const SizedBox(height: 5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.ink
                  : Colors.white.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(7),
              boxShadow: [
                BoxShadow(
                  color: AppColors.ink.withValues(alpha: 0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              member.firstName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.5,
                height: 1.15,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.1,
                color: selected ? Colors.white : AppColors.inkSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomePin extends StatelessWidget {
  const _HomePin({required this.count, required this.label});

  final int count;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.28),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(
                Icons.home_rounded,
                size: 22,
                color: AppColors.primary,
              ),
            ),
            Positioned(
              right: -5,
              top: -5,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                constraints: const BoxConstraints(minWidth: 19),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white, width: 1.6),
                ),
                child: Text(
                  '$count',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 10,
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.ink,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              height: 1.15,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}
