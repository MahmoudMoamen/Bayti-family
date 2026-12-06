import 'dart:math' as math;

import '../models/family_member.dart';

/// Distance in metres between two points (haversine).
double distanceMeters(double lat1, double lon1, double lat2, double lon2) {
  const earthRadius = 6371000.0;
  final dLat = _radians(lat2 - lat1);
  final dLon = _radians(lon2 - lon1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_radians(lat1)) *
          math.cos(_radians(lat2)) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  return 2 * earthRadius * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

double _radians(double degrees) => degrees * math.pi / 180;

/// A fix older than this counts as offline.
const Duration kStaleFixAfter = Duration(minutes: 10);

/// Turns a position into the status the family sees.
///
/// Rules, in order:
///  * not sharing, no fix, or a fix older than [kStaleFixAfter] -> offline
///  * inside the home radius -> home
///  * moving faster than [movingSpeedKmh] -> moving
///  * otherwise -> away
MemberStatus statusFrom({
  required bool sharing,
  required double? lat,
  required double? lon,
  required DateTime? fixAt,
  required double? homeLat,
  required double? homeLon,
  required double homeRadiusMeters,
  required double speedKmh,
  required DateTime now,
}) {
  if (!sharing) return MemberStatus.offline;
  if (lat == null || lon == null) return MemberStatus.unknown;
  if (fixAt == null) return MemberStatus.unknown;
  if (now.difference(fixAt) > kStaleFixAfter) return MemberStatus.offline;
  if (homeLat != null && homeLon != null) {
    final distance =
        distanceMeters(lat, lon, homeLat, homeLon);
    if (distance <= homeRadiusMeters) return MemberStatus.home;
  }
  if (speedKmh >= 6) return MemberStatus.moving;
  return MemberStatus.away;
}

/// Human label for a position, without a paid geocoder.
String placeLabel({
  required double lat,
  required double lon,
  required double? homeLat,
  required double? homeLon,
  required String homeLabel,
  required double homeRadiusMeters,
}) {
  if (homeLat == null || homeLon == null) {
    return 'Location shared';
  }
  final distance = distanceMeters(lat, lon, homeLat, homeLon);
  if (distance <= homeRadiusMeters) {
    return homeLabel;
  }
  if (distance < 1000) {
    return '${distance.round()} m from home';
  }
  final km = distance / 1000;
  return '${km.toStringAsFixed(km < 10 ? 1 : 0)} km from home';
}
