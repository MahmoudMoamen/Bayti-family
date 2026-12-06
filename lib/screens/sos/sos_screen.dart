import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../data/sample_data.dart';
import '../../services/whatsapp_alert_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/time_format.dart';
import '../../widgets/app_button.dart';
import '../../widgets/sos_button.dart';

class SosScreen extends StatelessWidget {
  const SosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
          child: _buildBody(context, state),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, AppState state) {
    switch (state.sosPhase) {
      case SosPhase.idle:
        return _IdleBody(state: state);
      case SosPhase.countdown:
        return _CountdownBody(state: state);
      case SosPhase.sending:
        return _SendingBody(state: state);
      case SosPhase.sent:
        return _SentBody(state: state);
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
  const _IdleBody({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Align(alignment: Alignment.centerLeft, child: _CloseButton()),
        const Spacer(),
        SosButton(size: 132, onPressed: state.startSos),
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
          text: 'Tapping SOS starts a 5-second countdown you can cancel.',
        ),
        const SizedBox(height: 10),
        _InfoRow(
          icon: Icons.chat_outlined,
          text: 'Each member gets their own WhatsApp message. Alerts are one-to-one.',
        ),
      ],
    );
  }
}

class _CountdownBody extends StatelessWidget {
  const _CountdownBody({required this.state});

  final AppState state;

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
            '${state.countdown}',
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
          'Your family will get a WhatsApp message with your location.',
          textAlign: TextAlign.center,
          style: AppText.body.copyWith(fontSize: 14.5),
        ),
        const Spacer(),
        PrimaryButton(
          label: 'Cancel alert',
          color: AppColors.ink,
          onPressed: state.cancelSos,
        ),
      ],
    );
  }
}

class _SendingBody extends StatelessWidget {
  const _SendingBody({required this.state});

  final AppState state;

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
          'Sending WhatsApp messages now.',
          style: AppText.body.copyWith(fontSize: 14.5),
        ),
        const SizedBox(height: 24),
        _DeliveryList(deliveries: state.deliveries),
        const Spacer(),
      ],
    );
  }
}

class _SentBody extends StatelessWidget {
  const _SentBody({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final me = state.me;
    final sentAt = state.sosSentAt ?? kDemoNow;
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
                '${state.deliveries.length} family members were messaged on WhatsApp at ${clockLabel(sentAt)}.',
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
                      WhatsAppAlert.message(
                        fromName: me.firstName,
                        place: me.placeName,
                        timeLabel: clockLabel(sentAt),
                      ),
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
              _DeliveryList(deliveries: state.deliveries),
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
                      'Demo build: delivery is simulated. See docs/WHATSAPP.md to send for real.',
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
          onPressed: state.cancelSos,
        ),
        const SizedBox(height: 10),
        SoftButton(
          label: 'Call 123 · ambulance',
          icon: Icons.call_outlined,
          height: 48,
          onPressed: () {},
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
                      if (deliveries[i].status == DeliveryStatus.sent)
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
                          color: deliveries[i].status == DeliveryStatus.sent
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
