import 'package:material_ui/material_ui.dart';

import '../models/family_member.dart';
import '../theme/app_colors.dart';

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    this.background,
    this.dot = true,
    this.compact = false,
  });

  final String label;
  final Color color;
  final Color? background;
  final bool dot;
  final bool compact;

  factory StatusPill.forMember(FamilyMember member, {bool compact = false}) {
    switch (member.status) {
      case MemberStatus.home:
        return StatusPill(
          label: 'At home',
          color: AppColors.ok,
          background: AppColors.okSoft,
          compact: compact,
        );
      case MemberStatus.moving:
        return StatusPill(
          label: 'Moving',
          color: AppColors.amber,
          background: AppColors.amberSoft,
          compact: compact,
        );
      case MemberStatus.away:
        return StatusPill(
          label: 'Out',
          color: AppColors.muted,
          background: AppColors.lineSoft,
          compact: compact,
        );
      case MemberStatus.offline:
        return StatusPill(
          label: member.sharing ? 'Offline' : 'Paused',
          color: AppColors.faint,
          background: AppColors.lineSoft,
          compact: compact,
        );
      case MemberStatus.unknown:
        return StatusPill(
          label: 'No GPS yet',
          color: AppColors.faint,
          background: AppColors.lineSoft,
          compact: compact,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 9,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: background ?? color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: compact ? 5 : 6,
              height: compact ? 5 : 6,
              decoration: BoxDecoration(shape: BoxShape.circle, color: color),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: compact ? 10.5 : 11.5,
              fontWeight: FontWeight.w600,
              color: color,
              height: 1.1,
              letterSpacing: -0.1,
            ),
          ),
        ],
      ),
    );
  }
}
