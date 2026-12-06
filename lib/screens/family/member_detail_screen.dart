import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../models/family_member.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/time_format.dart';
import '../../widgets/app_button.dart';
import '../../widgets/bayti_map.dart';
import '../../widgets/member_avatar.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_pill.dart';

class MemberDetailScreen extends StatelessWidget {
  const MemberDetailScreen({super.key, required this.memberId, this.tiles});

  final String memberId;
  final TileProvider? tiles;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final family = controller.family;
    FamilyMember? member;
    for (final candidate in controller.members) {
      if (candidate.id == memberId) member = candidate;
    }
    if (member == null || family == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final person = member;
    final double top = MediaQuery.of(context).padding.top;
    final places = controller.activity
        .where((event) => event.memberId == person.id)
        .take(3)
        .toList();

    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 360,
            child: BaytiMap(
              family: family,
              members: [person],
              selectedId: person.id,
              initialZoom: 15,
              initialCenter: BaytiMap.pointFor(person),
              showGeofence: false,
              interactive: false,
              tileProvider: tiles,
            ),
          ),
          Positioned(
            top: 356,
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.line,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      MemberAvatar(member: person, size: 54, showStatus: true),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              person.name,
                              style: AppText.title.copyWith(
                                fontSize: 20,
                                letterSpacing: -0.6,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    person.placeName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.caption.copyWith(
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                                if (person.lastSeen != null) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    '·',
                                    style: AppText.caption.copyWith(
                                      color: AppColors.faint,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    timeAgo(person.lastSeen!),
                                    style: AppText.caption.copyWith(
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      StatusPill.forMember(person),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: SoftButton(
                          label: 'Chat',
                          icon: Icons.chat_bubble_outline_rounded,
                          height: 48,
                          onPressed: () => controller.launcher.message(
                            person.phone,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SoftButton(
                          label: 'Call',
                          icon: Icons.call_outlined,
                          height: 48,
                          onPressed: () =>
                              controller.launcher.call(person.phone),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SoftButton(
                          label: 'Route',
                          icon: Icons.near_me_outlined,
                          height: 48,
                          onPressed: () {
                            if (!person.hasPosition) return;
                            controller.launcher.open(
                              Uri.parse(
                                'https://www.google.com/maps/dir/?api=1&destination=${person.lat},${person.lon}',
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Row(
                      children: [
                        _Stat(
                          icon: Icons.battery_full,
                          label: 'Battery',
                          value: person.battery == null
                              ? 'Not sent'
                              : '${person.battery}%',
                          warn: person.battery != null &&
                              person.battery! <=
                                  controller.settings.lowBatteryThreshold,
                        ),
                        const _VDivider(),
                        _Stat(
                          icon: Icons.speed_rounded,
                          label: 'Speed',
                          value: person.speedKmh > 1
                              ? '${person.speedKmh.toStringAsFixed(0)} km/h'
                              : 'Still',
                        ),
                        const _VDivider(),
                        _Stat(
                          icon: Icons.update_rounded,
                          label: 'Updated',
                          value: person.lastSeen == null
                              ? '—'
                              : shortAgo(person.lastSeen!),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  const SectionHeader(title: 'Recent activity'),
                  const SizedBox(height: 14),
                  if (places.isEmpty)
                    Text(
                      'Nothing yet. Arrivals and departures show up here.',
                      style: AppText.caption.copyWith(fontSize: 12.5),
                    )
                  else
                    Column(
                      children: [
                        for (final event in places)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        event.title,
                                        style: AppText.bodyMedium.copyWith(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        clockLabel(event.at),
                                        style: AppText.caption.copyWith(
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primaryFaint,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.shield_outlined,
                          size: 17,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Location is shared with the family only while sharing is on.',
                            style: AppText.micro.copyWith(
                              color: AppColors.primaryDark,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: top + 8,
            left: 16,
            child: _RoundButton(
              icon: Icons.arrow_back_rounded,
              onTap: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.label,
    required this.value,
    this.warn = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 13,
                color: warn ? AppColors.amber : AppColors.faint,
              ),
              const SizedBox(width: 5),
              Text(
                label.toUpperCase(),
                style: AppText.overline.copyWith(fontSize: 9.5),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: AppText.bodyMedium.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: warn ? AppColors.amber : AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _VDivider extends StatelessWidget {
  const _VDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 34,
      margin: const EdgeInsets.symmetric(horizontal: 12),
      color: AppColors.lineSoft,
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap});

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
          child: Icon(icon, size: 20, color: AppColors.ink),
        ),
      ),
    );
  }
}
