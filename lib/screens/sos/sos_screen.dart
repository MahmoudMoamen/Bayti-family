import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../models/sos_alert.dart';
import '../../state/app_controller.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/time_format.dart';
import '../../widgets/app_button.dart';
import '../../widgets/sos_button.dart';

class SosScreen extends StatelessWidget {
  const SosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
          child: _body(context, controller),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, AppController controller) {
    switch (controller.sosPhase) {
      case SosPhase.idle:
        return _IdleBody(controller: controller);
      case SosPhase.countdown:
        return _CountdownBody(controller: controller);
      case SosPhase.sending:
        return _SendingBody(controller: controller);
      case SosPhase.sent:
        return _SentBody(controller: controller);
    }
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).maybePop(),
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.line),
          ),
          child: const Icon(Icons.close_rounded, size: 20, color: AppColors.ink),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: AppColors.faint),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: AppText.micro.copyWith(fontSize: 11.5, height: 1.45),
          ),
        ),
      ],
    );
  }
}

class _IdleBody extends StatelessWidget {
  const _IdleBody({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final others = controller.others.length;
    return Column(
      children: [
        const Align(alignment: Alignment.centerLeft, child: _CloseButton()),
        const Spacer(),
        SosButton(size: 132, onPressed: controller.startSos),
        const SizedBox(height: 36),
        Text(
          'Emergency alert',
          textAlign: TextAlign.center,
          style: AppText.display.copyWith(fontSize: 30),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            'Tells everyone in your family where you are and that you need help.',
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(fontSize: 14.5),
          ),
        ),
        const Spacer(),
        _InfoRow(
          icon: Icons.timer_outlined,
          text:
              'Tapping SOS starts a ${controller.countdownSeconds}-second countdown you can cancel.',
        ),
        const SizedBox(height: 10),
        _InfoRow(
          icon: Icons.groups_2_outlined,
          text: others == 0
              ? 'Nobody else is in the family yet, so invite someone first.'
              : 'Reaches $others ${others == 1 ? 'member' : 'members'} in your family instantly.',
        ),
        const SizedBox(height: 10),
        _InfoRow(
          icon: Icons.chat_outlined,
          text: controller.settings.whatsappHandoff
              ? 'WhatsApp opens with the alert ready to send, one member at a time.'
              : 'WhatsApp handoff is off in Settings. The alert still reaches the family in the app.',
        ),
      ],
    );
  }
}

class _CountdownBody extends StatelessWidget {
  const _CountdownBody({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Align(alignment: Alignment.centerLeft, child: _CloseButton()),
        const Spacer(),
        Container(
          width: 196,
          height: 196,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.accentSoft,
            border: Border.all(
              color: AppColors.accent.withValues(alpha: 0.35),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.accent.withValues(alpha: 0.18),
                blurRadius: 40,
                offset: const Offset(0, 18),
              ),
            ],
          ),
          child: Text(
            '${controller.countdown}',
            style: const TextStyle(
              fontSize: 88,
              height: 1.05,
              fontWeight: FontWeight.w700,
              letterSpacing: -2,
              color: AppColors.accent,
            ),
          ),
        ),
        const SizedBox(height: 30),
        Text('SENDING ALERT IN', style: AppText.overline),
        const SizedBox(height: 12),
        Text(
          'Your family will get your location and an alert.',
          textAlign: TextAlign.center,
          style: AppText.body.copyWith(fontSize: 14.5),
        ),
        const Spacer(),
        PrimaryButton(
          label: 'Cancel alert',
          color: AppColors.ink,
          onPressed: controller.cancelSos,
        ),
      ],
    );
  }
}

class _SendingBody extends StatelessWidget {
  const _SendingBody({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Align(alignment: Alignment.centerLeft, child: _CloseButton()),
        const Spacer(),
        const SizedBox(
          width: 54,
          height: 54,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            color: AppColors.accent,
          ),
        ),
        const SizedBox(height: 26),
        Text(
          'Alerting the family',
          style: AppText.display.copyWith(fontSize: 26),
        ),
        const SizedBox(height: 8),
        Text(
          'Writing the alert to your family now.',
          style: AppText.body.copyWith(fontSize: 14.5),
        ),
        const SizedBox(height: 24),
        _DeliveryList(deliveries: controller.deliveries),
        const Spacer(),
      ],
    );
  }
}

class _SentBody extends StatelessWidget {
  const _SentBody({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final alert = controller.myAlert;
    final sentAt = controller.sosSentAt ?? DateTime.now();
    final message = alert?.message ??
        'Your family has been alerted. Call back right away.';
    return Column(
      children: [
        const Align(alignment: Alignment.centerLeft, child: _CloseButton()),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(top: 6, bottom: 4),
            children: [
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(
                    color: AppColors.accentSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 34,
                    color: AppColors.accent,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Alert sent',
                textAlign: TextAlign.center,
                style: AppText.display.copyWith(fontSize: 28),
              ),
              const SizedBox(height: 8),
              Text(
                '${controller.deliveries.length} family ${controller.deliveries.length == 1 ? 'member was' : 'members were'} alerted at ${clockLabel(sentAt)}.',
                textAlign: TextAlign.center,
                style: AppText.caption.copyWith(fontSize: 13, height: 1.45),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9F6E9),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFD3EBD4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.chat_rounded,
                          size: 13,
                          color: Color(0xFF2E7D46),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'WhatsApp message',
                          style: AppText.micro.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF2E7D46),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      message,
                      style: AppText.small.copyWith(
                        fontSize: 12.5,
                        height: 1.5,
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _DeliveryList(deliveries: controller.deliveries),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 13,
                    color: AppColors.faint,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      controller.settings.whatsappHandoff
                          ? 'Each member also got the alert inside Bayti. WhatsApp was opened so you can send it from your own number.'
                          : 'Each member got the alert inside Bayti. WhatsApp handoff is off in Settings.',
                      style: AppText.micro.copyWith(
                        fontSize: 10.5,
                        height: 1.45,
                        color: AppColors.faint,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        PrimaryButton(
          label: "I'm safe, cancel alert",
          onPressed: controller.cancelSos,
        ),
        const SizedBox(height: 10),
        SoftButton(
          label: 'Call 123 · ambulance',
          icon: Icons.call_outlined,
          height: 48,
          onPressed: () => controller.launcher.call('123'),
        ),
      ],
    );
  }
}

class _DeliveryList extends StatelessWidget {
  const _DeliveryList({required this.deliveries});

  final List<AlertDelivery> deliveries;

  @override
  Widget build(BuildContext context) {
    if (deliveries.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.line),
        ),
        child: Text(
          'Nobody else is in this family yet.',
          style: AppText.caption.copyWith(fontSize: 12.5),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          for (var i = 0; i < deliveries.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                indent: 56,
                endIndent: 14,
                color: AppColors.lineSoft,
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE9F6E9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.chat_rounded,
                      size: 15,
                      color: Color(0xFF2E7D46),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      deliveries[i].memberName,
                      style: AppText.bodyMedium.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      if (deliveries[i].status == DeliveryStatus.delivered ||
                          deliveries[i].status == DeliveryStatus.opened)
                        const Icon(
                          Icons.done_all_rounded,
                          size: 14,
                          color: AppColors.ok,
                        ),
                      const SizedBox(width: 5),
                      Text(
                        deliveries[i].statusLabel,
                        style: AppText.micro.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color:
                              deliveries[i].status == DeliveryStatus.delivered ||
                                      deliveries[i].status ==
                                          DeliveryStatus.opened
                                  ? AppColors.ok
                                  : AppColors.faint,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
