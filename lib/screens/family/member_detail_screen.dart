import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../data/sample_data.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/time_format.dart';
import '../../widgets/app_button.dart';
import '../../widgets/family_map.dart';
import '../../widgets/member_avatar.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_pill.dart';

class MemberDetailScreen extends StatelessWidget {
  const MemberDetailScreen({super.key, required this.memberId});

  final String memberId;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final member = state.family.memberById(memberId);
    final double top = MediaQuery.of(context).padding.top;
    final fx = (member.lon - MapWindow.west) / (MapWindow.east - MapWindow.west);
    final fy =
        (MapWindow.north - member.lat) / (MapWindow.north - MapWindow.south);

    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 360,
            child: FamilyMap(
              family: state.family,
              members: [member],
              selectedId: member.id,
              zoom: 2.4,
              center: Offset(fx, fy),
              showLabels: false,
              showGeofence: false,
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
                      MemberAvatar(member: member, size: 54, showStatus: true),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              member.name,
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
                                    member.placeName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.caption.copyWith(
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '·',
                                  style: AppText.caption.copyWith(
                                    color: AppColors.faint,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  timeAgo(member.lastSeen, now: kDemoNow),
                                  style: AppText.caption.copyWith(
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      StatusPill.forMember(member),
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
                          onPressed: () {},
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SoftButton(
                          label: 'Call',
                          icon: Icons.call_outlined,
                          height: 48,
                          onPressed: () {},
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SoftButton(
                          label: 'Route',
                          icon: Icons.near_me_outlined,
                          height: 48,
                          onPressed: () {},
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
                          value: '${member.battery}%',
                          warn: member.batteryLow,
                        ),
                        const _VDivider(),
                        _Stat(
                          icon: Icons.speed_rounded,
                          label: 'Speed',
                          value: member.speedKmh > 0
                              ? '${member.speedKmh.toStringAsFixed(0)} km/h'
                              : 'Still',
                        ),
                        const _VDivider(),
                        _Stat(
                          icon: Icons.update_rounded,
                          label: 'Updated',
                          value: shortAgo(member.lastSeen, now: kDemoNow),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  const SectionHeader(title: 'Recent places'),
                  const SizedBox(height: 14),
                  _Timeline(
                    items: [
                      (member.placeName, 'Now'),
                      (state.family.homeLabel, 'Today · 7:48 AM'),
                      ('Nile Corniche', 'Yesterday · 6:20 PM'),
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
          Positioned(
            top: top + 8,
            right: 16,
            child: _RoundButton(icon: Icons.more_horiz_rounded, onTap: () {}),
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

class _Timeline extends StatelessWidget {
  const _Timeline({required this.items});

  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < items.length; i++)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 14,
                child: Column(
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      margin: const EdgeInsets.only(top: 3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == 0 ? AppColors.primary : AppColors.line,
                        border: i == 0
                            ? Border.all(
                                color: AppColors.primary.withValues(alpha: 0.25),
                                width: 3,
                              )
                            : null,
                      ),
                    ),
                    if (i < items.length - 1)
                      Container(
                        width: 1.4,
                        height: 32,
                        color: AppColors.lineSoft,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        items[i].$1,
                        style: AppText.bodyMedium.copyWith(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        items[i].$2,
                        style: AppText.caption.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
      ],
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
