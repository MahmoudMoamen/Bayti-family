import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../models/family_member.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_button.dart';
import '../../widgets/member_row.dart';
import '../../widgets/section_header.dart';
import 'member_detail_screen.dart';

class FamilyScreen extends StatelessWidget {
  const FamilyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final members = controller.members;
    final home = members.where((member) => member.atHome).toList();
    final out = members.where((member) => !member.atHome).toList();
    final family = controller.family;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 130),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Family', style: AppText.displaySmall),
                    const SizedBox(height: 4),
                    Text(
                      '${members.length} members · ${controller.homeCount} at home',
                      style: AppText.caption.copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SoftButton(
                label: 'Invite',
                icon: Icons.person_add_alt_1_rounded,
                height: 42,
                onPressed: () => _showInvite(context, controller),
              ),
            ],
          ),
          const SizedBox(height: 22),
          _Group(
            title: 'At home · ${home.length}',
            members: home,
            lowThreshold: controller.settings.lowBatteryThreshold,
            onOpen: (member) => _open(context, member),
          ),
          const SizedBox(height: 20),
          _Group(
            title: 'Out · ${out.length}',
            members: out,
            lowThreshold: controller.settings.lowBatteryThreshold,
            onOpen: (member) => _open(context, member),
          ),
          const SizedBox(height: 18),
          GestureDetector(
            onTap: () => _showInvite(context, controller),
            child: Container(
              height: 62,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.card.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.line, width: 1.2),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.primaryFaint,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.person_add_alt_1_rounded,
                      size: 17,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Add a member',
                          style: AppText.bodyMedium.copyWith(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Share code ${family?.inviteCode ?? ''}',
                          style: AppText.caption.copyWith(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.faint,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _open(BuildContext context, FamilyMember member) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MemberDetailScreen(memberId: member.id),
      ),
    );
  }

  void _showInvite(BuildContext context, dynamic controller) {
    final code = controller.family?.inviteCode as String? ?? '';
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
        decoration: const BoxDecoration(
          color: AppColors.canvas,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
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
            const SizedBox(height: 20),
            Text('Invite someone', style: AppText.title),
            const SizedBox(height: 8),
            Text(
              'They install Bayti, sign in with their own number, then choose "Join with a code" and type this.',
              style: AppText.body.copyWith(fontSize: 14),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  Text(
                    code,
                    style: AppText.title.copyWith(
                      fontSize: 22,
                      letterSpacing: 1.6,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: code));
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.copy_rounded, size: 20),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({
    required this.title,
    required this.members,
    required this.onOpen,
    required this.lowThreshold,
  });

  final String title;
  final List<FamilyMember> members;
  final ValueChanged<FamilyMember> onOpen;
  final int lowThreshold;

  @override
  Widget build(BuildContext context) {
    if (members.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: title),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.line),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.04),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              for (var i = 0; i < members.length; i++) ...[
                if (i > 0)
                  const Divider(
                    height: 1,
                    thickness: 1,
                    indent: 73,
                    endIndent: 14,
                    color: AppColors.lineSoft,
                  ),
                MemberRow(
                  member: members[i],
                  lowThreshold: lowThreshold,
                  onTap: () => onOpen(members[i]),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
