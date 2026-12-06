import 'package:material_ui/material_ui.dart';

import '../models/family_member.dart';
import '../theme/app_colors.dart';

class MemberAvatar extends StatelessWidget {
  const MemberAvatar({
    super.key,
    required this.member,
    this.size = 44,
    this.ring = true,
    this.showStatus = false,
  });

  final FamilyMember member;
  final double size;
  final bool ring;
  final bool showStatus;

  Color get _statusColor {
    switch (member.status) {
      case MemberStatus.home:
        return AppColors.ok;
      case MemberStatus.moving:
        return AppColors.amber;
      case MemberStatus.away:
        return AppColors.faint;
      case MemberStatus.offline:
        return AppColors.faint;
      case MemberStatus.unknown:
        return AppColors.line;
    }
  }

  @override
  Widget build(BuildContext context) {
    final avatar = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(member.color, Colors.white, 0.24)!,
            member.color,
          ],
        ),
        border:
            ring ? Border.all(color: Colors.white, width: size * 0.055) : null,
        boxShadow: [
          BoxShadow(
            color: member.color.withValues(alpha: 0.26),
            blurRadius: size * 0.32,
            offset: Offset(0, size * 0.1),
          ),
        ],
      ),
      child: Text(
        member.initials,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.36,
          letterSpacing: 0.2,
          height: 1,
        ),
      ),
    );

    if (!showStatus) return avatar;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: size * 0.3,
            height: size * 0.3,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _statusColor,
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}
