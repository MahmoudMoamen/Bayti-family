import 'package:material_ui/material_ui.dart';

enum MemberStatus { home, away, moving, offline }

/// One person in the family.
@immutable
class FamilyMember {
  const FamilyMember({
    required this.id,
    required this.name,
    required this.phone,
    required this.relation,
    required this.color,
    required this.lat,
    required this.lon,
    required this.placeName,
    required this.status,
    required this.battery,
    required this.lastSeen,
    this.speedKmh = 0,
    this.isMe = false,
  });

  final String id;
  final String name;
  final String phone;
  final String relation;
  final Color color;
  final double lat;
  final double lon;
  final String placeName;
  final MemberStatus status;
  final int battery;
  final DateTime lastSeen;
  final double speedKmh;
  final bool isMe;

  bool get atHome => status == MemberStatus.home;

  bool get batteryLow => battery <= 20;

  String get firstName {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? name : parts.first;
  }

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  String get statusLabel {
    switch (status) {
      case MemberStatus.home:
        return 'At home';
      case MemberStatus.moving:
        return 'Moving';
      case MemberStatus.away:
        return 'Out';
      case MemberStatus.offline:
        return 'Offline';
    }
  }

  FamilyMember copyWith({
    MemberStatus? status,
    String? placeName,
    double? lat,
    double? lon,
    DateTime? lastSeen,
  }) {
    return FamilyMember(
      id: id,
      name: name,
      phone: phone,
      relation: relation,
      color: color,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      placeName: placeName ?? this.placeName,
      status: status ?? this.status,
      battery: battery,
      lastSeen: lastSeen ?? this.lastSeen,
      speedKmh: speedKmh,
      isMe: isMe,
    );
  }
}
