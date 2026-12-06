import 'package:material_ui/material_ui.dart';

import '../models/family_member.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../utils/time_format.dart';
import 'member_avatar.dart';
import 'status_pill.dart';

class BatteryTag extends StatelessWidget {
  const BatteryTag({
    super.key,
    required this.battery,
    this.compact = false,
    this.lowThreshold = 20,
  });

  final int? battery;
  final bool compact;
  final int lowThreshold;

  @override
  Widget build(BuildContext context) {
    final level = battery;
    if (level == null) return const SizedBox.shrink();
    final low = level <= lowThreshold;
    final color = low ? AppColors.amber : AppColors.muted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          low ? Icons.battery_alert : Icons.battery_full,
          size: compact ? 12 : 13,
          color: color,
        ),
        const SizedBox(width: 3),
        Text(
          '$level%',
          style: TextStyle(
            fontSize: compact ? 10.5 : 11.5,
            fontWeight: FontWeight.w600,
            color: color,
            height: 1.1,
          ),
        ),
      ],
    );
  }
}

class MemberRow extends StatelessWidget {
  const MemberRow({
    super.key,
    required this.member,
    this.onTap,
    this.lowThreshold = 20,
  });

  final FamilyMember member;
  final VoidCallback? onTap;
  final int lowThreshold;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              MemberAvatar(member: member, size: 46, showStatus: true),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            member.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.bodyMedium.copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        if (member.isMe) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'You',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Icons.place_outlined,
                          size: 13,
                          color: AppColors.faint,
                        ),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            member.placeName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption.copyWith(fontSize: 12.5),
                          ),
                        ),
                        const SizedBox(width: 8),
                        BatteryTag(
                          battery: member.battery,
                          compact: true,
                          lowThreshold: lowThreshold,
                        ),
                        if (member.lastSeen != null) ...[
                          const SizedBox(width: 6),
                          Text(
                            shortAgo(member.lastSeen!),
                            style: AppText.micro.copyWith(
                              fontSize: 10.5,
                              color: AppColors.faint,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusPill.forMember(member, compact: true),
              const SizedBox(width: 2),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.faint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
