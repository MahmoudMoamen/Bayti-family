import 'package:material_ui/material_ui.dart';

/// Where a member is, as far as the app can tell from their latest fix.
enum MemberStatus { home, away, moving, offline, unknown }

/// One person in the family.
@immutable
class FamilyMember {
  const FamilyMember({
    required this.id,
    required this.name,
    required this.phone,
    required this.relation,
    required this.colorValue,
    required this.lat,
    required this.lon,
    required this.placeName,
    required this.status,
    required this.lastSeen,
    this.battery,
    this.speedKmh = 0,
    this.isMe = false,
    this.sharing = true,
    this.role = 'member',
  });

  /// Firebase uid, or a locally generated id in single-device mode.
  final String id;
  final String name;
  final String phone;
  final String relation;

  /// Avatar colour, stored as an ARGB int so it survives Firestore and JSON.
  final int colorValue;

  final double? lat;
  final double? lon;
  final String placeName;
  final MemberStatus status;
  final DateTime? lastSeen;
  final int? battery;
  final double speedKmh;
  final bool isMe;

  /// False when this member paused location sharing.
  final bool sharing;

  /// `owner` can rename the family, move home and remove people.
  final String role;

  Color get color => Color(colorValue);

  bool get hasPosition => lat != null && lon != null;

  bool get atHome => status == MemberStatus.home;

  bool get online => status != MemberStatus.offline && status != MemberStatus.unknown;

  bool get batteryLow => battery != null && battery! <= 20;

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
      case MemberStatus.unknown:
        return 'Waiting for GPS';
    }
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'phone': phone,
        'relation': relation,
        'colorValue': colorValue,
        'lat': lat,
        'lon': lon,
        'placeName': placeName,
        'status': status.name,
        'lastSeen': lastSeen?.toIso8601String(),
        'battery': battery,
        'speedKmh': speedKmh,
        'sharing': sharing,
        'role': role,
      };

  static FamilyMember fromJson(Map<String, dynamic> json) {
    return FamilyMember(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Member',
      phone: json['phone'] as String? ?? '',
      relation: json['relation'] as String? ?? 'Family',
      colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFF1F6F5C,
      lat: (json['lat'] as num?)?.toDouble(),
      lon: (json['lon'] as num?)?.toDouble(),
      placeName: json['placeName'] as String? ?? 'Location not shared yet',
      status: MemberStatus.values.firstWhere(
        (status) => status.name == json['status'],
        orElse: () => MemberStatus.unknown,
      ),
      lastSeen: DateTime.tryParse(json['lastSeen'] as String? ?? ''),
      battery: (json['battery'] as num?)?.toInt(),
      speedKmh: (json['speedKmh'] as num?)?.toDouble() ?? 0,
      sharing: json['sharing'] as bool? ?? true,
      role: json['role'] as String? ?? 'member',
    );
  }

  FamilyMember copyWith({
    String? name,
    String? relation,
    int? colorValue,
    double? lat,
    double? lon,
    String? placeName,
    MemberStatus? status,
    DateTime? lastSeen,
    int? battery,
    double? speedKmh,
    bool? isMe,
    bool? sharing,
    String? role,
  }) {
    return FamilyMember(
      id: id,
      name: name ?? this.name,
      phone: phone,
      relation: relation ?? this.relation,
      colorValue: colorValue ?? this.colorValue,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      placeName: placeName ?? this.placeName,
      status: status ?? this.status,
      lastSeen: lastSeen ?? this.lastSeen,
      battery: battery ?? this.battery,
      speedKmh: speedKmh ?? this.speedKmh,
      isMe: isMe ?? this.isMe,
      sharing: sharing ?? this.sharing,
      role: role ?? this.role,
    );
  }

  /// Same member, marked as the signed-in user.
  FamilyMember asMe() => copyWith(isMe: true);
}
