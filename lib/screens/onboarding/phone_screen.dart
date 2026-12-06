import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../data/backend.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_button.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/error_banner.dart';

class PhoneScreen extends StatefulWidget {
  const PhoneScreen({super.key});

  @override
  State<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends State<PhoneScreen> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _normalise(String raw) {
    var digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('00')) digits = digits.substring(2);
    if (digits.startsWith('0')) digits = '20${digits.substring(1)}';
    if (digits.length == 10 && digits.startsWith('1')) digits = '20$digits';
    return digits;
  }

  Future<void> _send() async {
    final controller = AppScope.of(context);
    await controller.requestCode(_normalise(_controller.text));
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final shared = controller.backend.mode == BackendMode.firebase;
    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            top: -110,
            right: -80,
            child: _Blob(size: 300, color: AppColors.primarySoft),
          ),
          Positioned(
            bottom: 40,
            left: -120,
            child: _Blob(size: 260, color: AppColors.amberSoft),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 14),
                  const _BrandRow(),
                  const Spacer(flex: 3),
                  Text(
                    'Know where everyone is, without asking.',
                    style: AppText.display,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'One map for the whole family. Who is home, who is out, and a single tap if anyone needs help.',
                    style: AppText.body.copyWith(fontSize: 15.5),
                  ),
                  const Spacer(flex: 4),
                  _PhoneField(controller: _controller, onSubmit: _send),
                  if (controller.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    ErrorBanner(
                      message: controller.errorMessage!,
                      onDismiss: controller.clearError,
                    ),
                  ],
                  const SizedBox(height: 14),
                  PrimaryButton(
                    label: 'Send code',
                    icon: Icons.arrow_forward_rounded,
                    loading: controller.busy,
                    onPressed: _send,
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Text(
                      shared
                          ? 'We will text you a 6-digit code.'
                          : 'Any 6-digit code works on this phone.',
                      style: AppText.micro.copyWith(color: AppColors.faint),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ModeNote(label: controller.modeLabel, shared: shared),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        size: 14,
                        color: AppColors.faint,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Your number is only shared with people in your family.',
                          style: AppText.micro.copyWith(color: AppColors.faint),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandRow extends StatelessWidget {
  const _BrandRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const BrandMark(size: 42),
        const SizedBox(width: 11),
        Text(
          'Bayti',
          style: AppText.subtitle.copyWith(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.line),
          ),
          child: Text(
            'Family safety',
            style: AppText.micro.copyWith(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AppColors.inkSoft,
            ),
          ),
        ),
      ],
    );
  }
}

class _PhoneField extends StatelessWidget {
  const _PhoneField({required this.controller, required this.onSubmit});

  final TextEditingController controller;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 62,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Text(
            '+20',
            style: AppText.bodyMedium.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 12),
          Container(width: 1, height: 24, color: AppColors.line),
          const SizedBox(width: 14),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.phone,
              autofillHints: const <String>[AutofillHints.telephoneNumber],
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')),
              ],
              onSubmitted: (_) => onSubmit(),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
                color: AppColors.ink,
              ),
              decoration: const InputDecoration(hintText: '100 123 4567'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
          stops: const [0.25, 1],
        ),
      ),
    );
  }
}
