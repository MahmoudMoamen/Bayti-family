import 'package:flutter/foundation.dart';

import 'activity_event.dart';
import 'family_member.dart';

/// The household: its people, the shared home, and the recent feed.
@immutable
class Family {
  const Family({
    required this.id,
    required this.name,
    required this.inviteCode,
    required this.ownerId,
    required this.homeLat,
    required this.homeLon,
    required this.homeLabel,
    required this.homeRadiusMeters,
    required this.members,
    this.activity = const <ActivityEvent>[],
    this.latestAlertId,
  });

  final String id;
  final String name;
  final String inviteCode;
  final String ownerId;

  /// Home can be empty until someone sets it from their phone.
  final double? homeLat;
  final double? homeLon;
  final String homeLabel;
  final double homeRadiusMeters;

  final List<FamilyMember> members;
  final List<ActivityEvent> activity;
  final String? latestAlertId;

  bool get hasHome => homeLat != null && homeLon != null;

  int get homeCount => members.where((member) => member.atHome).length;

  int get outCount =>
      members.where((member) => !member.atHome && member.status != MemberStatus.unknown).length;

  int get onlineCount => members.where((member) => member.online).length;

  FamilyMember? get me {
    for (final member in members) {
      if (member.isMe) return member;
    }
    return members.isEmpty ? null : members.first;
  }

  FamilyMember? memberById(String id) {
    for (final member in members) {
      if (member.id == id) return member;
    }
    return null;
  }

  Family copyWith({
    String? name,
    double? homeLat,
    double? homeLon,
    String? homeLabel,
    double? homeRadiusMeters,
    List<FamilyMember>? members,
    List<ActivityEvent>? activity,
    String? latestAlertId,
  }) {
    return Family(
      id: id,
      name: name ?? this.name,
      inviteCode: inviteCode,
      ownerId: ownerId,
      homeLat: homeLat ?? this.homeLat,
      homeLon: homeLon ?? this.homeLon,
      homeLabel: homeLabel ?? this.homeLabel,
      homeRadiusMeters: homeRadiusMeters ?? this.homeRadiusMeters,
      members: members ?? this.members,
      activity: activity ?? this.activity,
      latestAlertId: latestAlertId ?? this.latestAlertId,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'inviteCode': inviteCode,
        'ownerId': ownerId,
        'homeLat': homeLat,
        'homeLon': homeLon,
        'homeLabel': homeLabel,
        'homeRadiusMeters': homeRadiusMeters,
        'members': members.map((member) => member.toJson()).toList(),
        'activity': activity.map((event) => event.toJson()).toList(),
        'latestAlertId': latestAlertId,
      };

  static Family fromJson(Map<String, dynamic> json) {
    final members = <FamilyMember>[
      for (final raw in (json['members'] as List<dynamic>? ?? <dynamic>[]))
        FamilyMember.fromJson(Map<String, dynamic>.from(raw as Map)),
    ];
    final activity = <ActivityEvent>[
      for (final raw in (json['activity'] as List<dynamic>? ?? <dynamic>[]))
        ActivityEvent.fromJson(Map<String, dynamic>.from(raw as Map)),
    ];
    return Family(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'My family',
      inviteCode: json['inviteCode'] as String? ?? '',
      ownerId: json['ownerId'] as String? ?? '',
      homeLat: (json['homeLat'] as num?)?.toDouble(),
      homeLon: (json['homeLon'] as num?)?.toDouble(),
      homeLabel: json['homeLabel'] as String? ?? 'Home',
      homeRadiusMeters: (json['homeRadiusMeters'] as num?)?.toDouble() ?? 300,
      members: members,
      activity: activity,
      latestAlertId: json['latestAlertId'] as String?,
    );
  }
}
