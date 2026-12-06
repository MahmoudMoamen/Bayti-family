import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_button.dart';
import '../../widgets/error_banner.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  Timer? _ticker;
  int _secondsLeft = 30;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onCodeChanged);
    _startTicker();
  }

  void _startTicker() {
    _ticker?.cancel();
    setState(() => _secondsLeft = 30);
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft -= 1);
      }
    });
  }

  void _onCodeChanged() {
    setState(() {});
    if (_controller.text.length == 6 && !_submitting) {
      unawaited(_verify());
    }
  }

  Future<void> _verify() async {
    final controller = AppScope.of(context);
    _submitting = true;
    await controller.confirmCode(_controller.text);
    if (mounted) setState(() => _submitting = false);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _controller.removeListener(_onCodeChanged);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String get _code => _controller.text;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final phone = controller.pendingPhone;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              _CircleButton(
                icon: Icons.arrow_back_rounded,
                onTap: controller.backToPhone,
              ),
              const SizedBox(height: 28),
              Text('Enter the code', style: AppText.display),
              const SizedBox(height: 10),
              Text(
                'We sent a 6-digit code to +$phone.',
                style: AppText.body.copyWith(fontSize: 15.5),
              ),
              const SizedBox(height: 28),
              Stack(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(6, (index) {
                      final filled = index < _code.length;
                      final active = index == _code.length;
                      return Container(
                        width: 48,
                        height: 58,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: active ? AppColors.primary : AppColors.line,
                            width: active ? 1.6 : 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.ink.withValues(alpha: 0.04),
                              blurRadius: 12,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Text(
                          filled ? _code[index] : '',
                          style: AppText.title.copyWith(fontSize: 22),
                        ),
                      );
                    }),
                  ),
                  Positioned.fill(
                    child: Opacity(
                      opacity: 0,
                      child: TextField(
                        controller: _controller,
                        focusNode: _focusNode,
                        autofocus: true,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        showCursor: false,
                        enableInteractiveSelection: false,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(counterText: ''),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Text(
                    _secondsLeft > 0
                        ? 'Resend in 0:${_secondsLeft.toString().padLeft(2, '0')}'
                        : 'Code not there?',
                    style: AppText.caption,
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: _secondsLeft > 0
                        ? null
                        : () async {
                            await controller.resendCode();
                            _startTicker();
                          },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryFaint,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.18),
                        ),
                      ),
                      child: Text(
                        'Resend code',
                        style: AppText.micro.copyWith(
                          color: _secondsLeft > 0
                              ? AppColors.faint
                              : AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (controller.codeHint != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.amberSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 15,
                        color: AppColors.amber,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          controller.codeHint!,
                          style: AppText.micro.copyWith(
                            fontSize: 11.5,
                            height: 1.4,
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (controller.errorMessage != null) ...[
                const SizedBox(height: 14),
                ErrorBanner(
                  message: controller.errorMessage!,
                  onDismiss: controller.clearError,
                ),
              ],
              const Spacer(),
              PrimaryButton(
                label: 'Verify',
                loading: controller.busy || _submitting,
                onPressed: _code.length == 6 ? _verify : null,
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  'Wrong number? Go back and change it.',
                  style: AppText.micro.copyWith(color: AppColors.faint),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.line),
          ),
          child: Icon(icon, size: 20, color: AppColors.ink),
        ),
      ),
    );
  }
}
