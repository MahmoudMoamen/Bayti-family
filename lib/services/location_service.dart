import 'dart:async';

import 'package:geolocator/geolocator.dart';

/// One GPS reading.
class Fix {
  const Fix({
    required this.lat,
    required this.lon,
    required this.at,
    this.accuracyMeters,
    this.speedKmh = 0,
  });

  final double lat;
  final double lon;
  final DateTime at;
  final double? accuracyMeters;
  final double speedKmh;
}

enum LocationAccess { granted, denied, deniedForever, serviceDisabled, unsupported }

/// The phone's GPS, behind an interface so tests never touch a plugin.
abstract class LocationService {
  Future<LocationAccess> ensureAccess();

  Future<Fix?> currentFix();

  Stream<Fix> watch({
    required Duration interval,
    required int distanceFilterMeters,
  });

  Future<bool> openSettings();

  /// False on platforms without a GPS plugin (web, tests).
  bool get isAvailable;
}

class GeolocatorLocationService implements LocationService {
  @override
  bool get isAvailable => true;

  @override
  Future<LocationAccess> ensureAccess() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return LocationAccess.serviceDisabled;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return LocationAccess.deniedForever;
      }
      if (permission == LocationPermission.denied) {
        return LocationAccess.denied;
      }
      return LocationAccess.granted;
    } on Object {
      return LocationAccess.unsupported;
    }
  }

  @override
  Future<Fix?> currentFix() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return _fixFrom(position);
    } on Object {
      try {
        final last = await Geolocator.getLastKnownPosition();
        return last == null ? null : _fixFrom(last);
      } on Object {
        return null;
      }
    }
  }

  @override
  Stream<Fix> watch({
    required Duration interval,
    required int distanceFilterMeters,
  }) {
    try {
      return Geolocator.getPositionStream(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: distanceFilterMeters,
          timeLimit: interval + const Duration(seconds: 30),
        ),
      ).map(_fixFrom);
    } on Object {
      return const Stream<Fix>.empty();
    }
  }

  @override
  Future<bool> openSettings() async {
    try {
      return await Geolocator.openAppSettings();
    } on Object {
      return false;
    }
  }

  Fix _fixFrom(Position position) {
    return Fix(
      lat: position.latitude,
      lon: position.longitude,
      at: position.timestamp,
      accuracyMeters: position.accuracy,
      speedKmh: position.speed.isFinite && position.speed > 0
          ? position.speed * 3.6
          : 0,
    );
  }
}

/// Used on web and in tests: reports a fixed position and never asks for
/// permission.
class FixedLocationService implements LocationService {
  FixedLocationService({this.fix, this.access = LocationAccess.granted});

  Fix? fix;
  LocationAccess access;

  @override
  bool get isAvailable => false;

  @override
  Future<LocationAccess> ensureAccess() async => access;

  @override
  Future<Fix?> currentFix() async => fix;

  @override
  Stream<Fix> watch({
    required Duration interval,
    required int distanceFilterMeters,
  }) async* {
    if (fix != null) yield fix!;
  }

  @override
  Future<bool> openSettings() async => false;
}
