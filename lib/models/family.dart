import 'package:flutter/foundation.dart';

import 'activity_event.dart';
import 'family_member.dart';

/// The family group: members, the shared home, and the recent activity feed.
@immutable
class Family {
  const Family({
    required this.id,
    required this.name,
    required this.inviteCode,
    required this.homeLabel,
    required this.homeLat,
    required this.homeLon,
    required this.members,
    required this.activity,
  });

  final String id;
  final String name;
  final String inviteCode;
  final String homeLabel;
  final double homeLat;
  final double homeLon;
  final List<FamilyMember> members;
  final List<ActivityEvent> activity;

  int get homeCount => members.where((member) => member.atHome).length;

  int get outCount => members.length - homeCount;

  FamilyMember get me => members.firstWhere(
        (member) => member.isMe,
        orElse: () => members.first,
      );

  FamilyMember memberById(String id) => members.firstWhere(
        (member) => member.id == id,
        orElse: () => members.first,
      );
}
