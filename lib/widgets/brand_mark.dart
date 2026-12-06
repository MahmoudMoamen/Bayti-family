import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// The Bayti mark: a warm green tile with a house cut out of it.
/// The launcher icon uses the same shape (see assets/icon).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 42});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.33),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: size * 0.38,
            offset: Offset(0, size * 0.19),
          ),
        ],
      ),
      child: CustomPaint(painter: _MarkPainter(size: size)),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter({required this.size});

  final double size;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final w = canvasSize.width;
    final h = canvasSize.height;
    final roof = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.075
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Roof: a wide chevron.
    final peak = Offset(w * 0.5, h * 0.28);
    final left = Offset(w * 0.22, h * 0.5);
    final right = Offset(w * 0.78, h * 0.5);
    final path = Path()
      ..moveTo(left.dx, left.dy)
      ..lineTo(peak.dx, peak.dy)
      ..lineTo(right.dx, right.dy);
    canvas.drawPath(path, roof);

    // Walls.
    final wall = Path()
      ..moveTo(w * 0.31, h * 0.47)
      ..lineTo(w * 0.31, h * 0.74)
      ..lineTo(w * 0.69, h * 0.74)
      ..lineTo(w * 0.69, h * 0.47);
    canvas.drawPath(wall, roof);

    // A small amber light in the doorway: someone is home.
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.62),
      w * 0.055,
      Paint()..color = const Color(0xFFF2C879),
    );
  }

  @override
  bool shouldRepaint(covariant _MarkPainter oldDelegate) =>
      oldDelegate.size != size;
}
