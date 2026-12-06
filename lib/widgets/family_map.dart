import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/family.dart';
import '../models/family_member.dart';
import '../theme/app_colors.dart';
import 'member_avatar.dart';

/// Geographic window of `assets/images/map_cairo.jpg`.
///
/// The image is a stitched, muted OpenStreetMap render of central Cairo, so
/// pins land on their real neighbourhoods. Swap this for a live map provider
/// later - see docs/BACKEND.md.
class MapWindow {
  const MapWindow._();

  static const double north = 30.1239;
  static const double south = 29.80907;
  static const double west = 31.14899;
  static const double east = 31.31696;

  static Offset project(
    double lat,
    double lon,
    Size size, {
    double zoom = 1,
    Offset center = const Offset(0.5, 0.5),
  }) {
    final fx = (lon - west) / (east - west);
    final fy = (north - lat) / (north - south);
    final zx = (fx - center.dx) * zoom + center.dx;
    final zy = (fy - center.dy) * zoom + center.dy;
    return Offset(zx * size.width, zy * size.height);
  }

  static double metersToPixels(double meters, double widthPx) {
    final spanMeters =
        (east - west) * 111320 * math.cos(north * math.pi / 180);
    return meters / spanMeters * widthPx;
  }
}

class FamilyMap extends StatelessWidget {
  const FamilyMap({
    super.key,
    required this.family,
    this.members,
    this.selectedId,
    this.onSelect,
    this.zoom = 1,
    this.center = const Offset(0.5, 0.5),
    this.showLabels = true,
    this.showGeofence = true,
    this.showAttribution = true,
    this.geofenceMeters = 1200,
    this.onHomeTap,
  });

  final Family family;
  final List<FamilyMember>? members;
  final String? selectedId;
  final ValueChanged<FamilyMember>? onSelect;
  final double zoom;
  final Offset center;
  final bool showLabels;
  final bool showGeofence;
  final bool showAttribution;
  final double geofenceMeters;
  final VoidCallback? onHomeTap;

  @override
  Widget build(BuildContext context) {
    final list = members ?? family.members;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final home = MapWindow.project(
          family.homeLat,
          family.homeLon,
          size,
          zoom: zoom,
          center: center,
        );
        final fence = MapWindow.metersToPixels(geofenceMeters, size.width) * zoom;

        return ClipRect(
          child: Stack(
            children: [
              Positioned.fill(
                child: Transform.scale(
                  scale: zoom,
                  alignment: Alignment(center.dx * 2 - 1, center.dy * 2 - 1),
                  child: Image.asset(
                    'assets/images/map_cairo.jpg',
                    fit: BoxFit.cover,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (context, error, stack) =>
                        const ColoredBox(color: AppColors.mapTint),
                  ),
                ),
              ),
              if (showGeofence)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _HomeGeofencePainter(center: home, radius: fence),
                    ),
                  ),
                ),
              if (showLabels)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _DistrictLabelPainter(zoom: zoom, center: center),
                    ),
                  ),
                ),
              ...list.where((member) => !member.atHome).map((member) {
                final point = MapWindow.project(
                  member.lat,
                  member.lon,
                  size,
                  zoom: zoom,
                  center: center,
                );
                final selected = member.id == selectedId;
                return Positioned(
                  left: point.dx - 52,
                  top: point.dy - (selected ? 31 : 25),
                  width: 104,
                  child: MemberPin(
                    member: member,
                    selected: selected,
                    onTap: onSelect == null ? null : () => onSelect!(member),
                  ),
                );
              }),
              if (list.any((member) => member.atHome))
                Positioned(
                  left: home.dx - 52,
                  top: home.dy - 23,
                  width: 104,
                  child: _HomeMarker(
                    count: list.where((member) => member.atHome).length,
                    label: 'Home',
                    onTap: onHomeTap,
                  ),
                ),
              if (showAttribution)
                Positioned(
                  right: 12,
                  bottom: 8,
                  child: Text(
                    '© OpenStreetMap',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w500,
                      color: AppColors.muted.withValues(alpha: 0.7),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class MemberPin extends StatelessWidget {
  const MemberPin({
    super.key,
    required this.member,
    this.selected = false,
    this.onTap,
  });

  final FamilyMember member;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final double avatarSize = selected ? 50 : 42;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.all(selected ? 3.5 : 2.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? AppColors.primary : Colors.white,
              boxShadow: [
                BoxShadow(
                  color: AppColors.ink.withValues(alpha: 0.18),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: MemberAvatar(
              member: member,
              size: avatarSize,
              ring: false,
            ),
          ),
          const SizedBox(height: 5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.ink
                  : Colors.white.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(7),
              boxShadow: [
                BoxShadow(
                  color: AppColors.ink.withValues(alpha: 0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              member.firstName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.5,
                height: 1.15,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.1,
                color: selected ? Colors.white : AppColors.inkSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeGeofencePainter extends CustomPainter {
  _HomeGeofencePainter({required this.center, required this.radius});

  final Offset center;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (radius <= 0) return;
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = AppColors.primary.withValues(alpha: 0.10),
    );
    final stroke = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    _dashedCircle(canvas, center, radius, stroke);
    canvas.drawCircle(center, 3.4, Paint()..color = AppColors.primary);
    canvas.drawCircle(
      center,
      3.4,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  void _dashedCircle(Canvas canvas, Offset c, double r, Paint paint) {
    const double dash = 5;
    const double gap = 6;
    final double circumference = 2 * math.pi * r;
    final int count = (circumference / (dash + gap)).floor();
    if (count <= 0) {
      canvas.drawCircle(c, r, paint);
      return;
    }
    final double step = (dash + gap) / r;
    final double sweep = dash / r;
    final rect = Rect.fromCircle(center: c, radius: r);
    for (var i = 0; i < count; i++) {
      canvas.drawArc(rect, i * step, sweep, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _HomeGeofencePainter oldDelegate) {
    return oldDelegate.center != center || oldDelegate.radius != radius;
  }
}

class _MapLabel {
  const _MapLabel(this.text, this.lat, this.lon);
  final String text;
  final double lat;
  final double lon;
}

class _DistrictLabelPainter extends CustomPainter {
  _DistrictLabelPainter({required this.zoom, required this.center});

  final double zoom;
  final Offset center;

  static const List<_MapLabel> _labels = <_MapLabel>[
    _MapLabel('MAADI', 29.9538, 31.2615),
    _MapLabel('GIZA', 30.0090, 31.2035),
    _MapLabel('DOWNTOWN', 30.0525, 31.2435),
    _MapLabel('ZAMALEK', 30.0645, 31.2195),
    _MapLabel('NILE', 29.9970, 31.2275),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final label in _labels) {
      final point = MapWindow.project(
        label.lat,
        label.lon,
        size,
        zoom: zoom,
        center: center,
      );
      if (point.dx < -60 ||
          point.dx > size.width + 60 ||
          point.dy < -30 ||
          point.dy > size.height + 30) {
        continue;
      }
      final painter = TextPainter(
        text: TextSpan(
          text: label.text,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 2.4,
            color: AppColors.muted.withValues(alpha: 0.6),
            shadows: [
              Shadow(
                color: Colors.white.withValues(alpha: 0.95),
                blurRadius: 6,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        point - Offset(painter.width / 2, painter.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DistrictLabelPainter oldDelegate) {
    return oldDelegate.zoom != zoom || oldDelegate.center != center;
  }
}

class _HomeMarker extends StatelessWidget {
  const _HomeMarker({required this.count, required this.label, this.onTap});

  final int count;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primary, width: 2.5),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.28),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.home_rounded,
                  size: 22,
                  color: AppColors.primary,
                ),
              ),
              Positioned(
                right: -5,
                top: -5,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  constraints: const BoxConstraints(minWidth: 19),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white, width: 1.6),
                  ),
                  child: Text(
                    '$count',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 10,
                      height: 1.1,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.ink,
              borderRadius: BorderRadius.circular(7),
              boxShadow: [
                BoxShadow(
                  color: AppColors.ink.withValues(alpha: 0.16),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 10.5,
                height: 1.15,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
