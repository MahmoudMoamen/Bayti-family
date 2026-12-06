import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Floating emergency button with a slow breathing ring.
class SosButton extends StatefulWidget {
  const SosButton({super.key, required this.onPressed, this.size = 62});

  final VoidCallback onPressed;
  final double size;

  @override
  State<SosButton> createState() => _SosButtonState();
}

class _SosButtonState extends State<SosButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double box = widget.size * 1.9;
    return SizedBox(
      width: box,
      height: box,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Stack(
            alignment: Alignment.center,
            children: [
              for (final double offset in <double>[0, 0.5])
                _ring((_controller.value + offset) % 1),
              child!,
            ],
          );
        },
        child: Material(
          color: AppColors.accent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          elevation: 6,
          shadowColor: AppColors.accent.withValues(alpha: 0.5),
          child: InkWell(
            onTap: widget.onPressed,
            child: SizedBox(
              width: widget.size,
              height: widget.size,
              child: Center(
                child: Text(
                  'SOS',
                  style: TextStyle(
                    fontSize: widget.size * 0.24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: Colors.white,
                    height: 1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _ring(double t) {
    final double diameter = widget.size + t * widget.size * 0.85;
    return IgnorePointer(
      child: Container(
        width: diameter,
        height: diameter,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.accent.withValues(alpha: (1 - t) * 0.32),
            width: 1.6,
          ),
        ),
      ),
    );
  }
}

