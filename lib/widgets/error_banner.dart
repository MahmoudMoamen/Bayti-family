import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Inline error used across onboarding and settings.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner({super.key, required this.message, this.onDismiss});

  final String message;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 16,
            color: AppColors.accentDark,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: AppText.caption.copyWith(
                fontSize: 12.5,
                height: 1.4,
                color: AppColors.accentDark,
              ),
            ),
          ),
          if (onDismiss != null)
            GestureDetector(
              onTap: onDismiss,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: AppColors.accentDark,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Small line explaining which backend is running.
class ModeNote extends StatelessWidget {
  const ModeNote({super.key, required this.label, this.shared = false});

  final String label;
  final bool shared;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          shared ? Icons.cloud_done_outlined : Icons.phone_iphone_rounded,
          size: 12,
          color: AppColors.faint,
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            shared
                ? 'Syncing with your family across phones'
                : 'Saved on this phone · syncing across phones needs Firebase',
            style: AppText.micro.copyWith(
              fontSize: 10.5,
              color: AppColors.faint,
            ),
          ),
        ),
      ],
    );
  }
}
