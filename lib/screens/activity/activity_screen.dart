import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../models/activity_event.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/time_format.dart';
import '../../widgets/section_header.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final now = DateTime.now();
    final today = <ActivityEvent>[];
    final earlier = <ActivityEvent>[];
    for (final event in controller.activity) {
      final sameDay = event.at.year == now.year &&
          event.at.month == now.month &&
          event.at.day == now.day;
      (sameDay ? today : earlier).add(event);
    }

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 130),
        children: [
          Text('Activity', style: AppText.displaySmall),
          const SizedBox(height: 4),
          Text(
            'Arrivals, departures and alerts from your family',
            style: AppText.caption.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 22),
          if (today.isEmpty && earlier.isEmpty)
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.notifications_none_rounded,
                    size: 26,
                    color: AppColors.faint,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Nothing yet',
                    style: AppText.subtitle.copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'When someone arrives home, leaves, or sends an SOS, it lands here.',
                    textAlign: TextAlign.center,
                    style: AppText.caption.copyWith(fontSize: 12.5),
                  ),
                ],
              ),
            ),
          if (today.isNotEmpty) ...[
            const SectionHeader(title: 'Today'),
            const SizedBox(height: 10),
            _FeedCard(events: today),
            const SizedBox(height: 20),
          ],
          if (earlier.isNotEmpty) ...[
            const SectionHeader(title: 'Earlier'),
            const SizedBox(height: 10),
            _FeedCard(events: earlier),
          ],
        ],
      ),
    );
  }
}

class _FeedCard extends StatelessWidget {
  const _FeedCard({required this.events});

  final List<ActivityEvent> events;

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
          for (var i = 0; i < events.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                indent: 66,
                endIndent: 14,
                color: AppColors.lineSoft,
              ),
            _FeedRow(event: events[i]),
          ],
        ],
      ),
    );
  }
}

class _FeedRow extends StatelessWidget {
  const _FeedRow({required this.event});

  final ActivityEvent event;

  ({IconData icon, Color color, Color background}) get _style {
    switch (event.kind) {
      case ActivityKind.arrived:
        return (
          icon: Icons.login_rounded,
          color: AppColors.ok,
          background: AppColors.okSoft,
        );
      case ActivityKind.left:
        return (
          icon: Icons.logout_rounded,
          color: AppColors.primary,
          background: AppColors.primarySoft,
        );
      case ActivityKind.lowBattery:
        return (
          icon: Icons.battery_alert,
          color: AppColors.amber,
          background: AppColors.amberSoft,
        );
      case ActivityKind.sos:
        return (
          icon: Icons.emergency_share_rounded,
          color: AppColors.accent,
          background: AppColors.accentSoft,
        );
      case ActivityKind.joined:
        return (
          icon: Icons.person_add_alt_1_rounded,
          color: AppColors.primary,
          background: AppColors.primarySoft,
        );
      case ActivityKind.locationPaused:
        return (
          icon: Icons.location_off_outlined,
          color: AppColors.muted,
          background: AppColors.lineSoft,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = _style;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: style.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(style.icon, size: 18, color: style.color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  style: AppText.bodyMedium.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.15,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  event.subtitle,
                  style: AppText.caption.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            clockLabel(event.at),
            style: AppText.micro.copyWith(
              fontSize: 10.5,
              color: AppColors.faint,
            ),
          ),
        ],
      ),
    );
  }
}
