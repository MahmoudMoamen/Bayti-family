import 'package:material_ui/material_ui.dart';

import '../models/activity_event.dart';
import '../models/family.dart';
import '../models/family_member.dart';

/// Fixed "now" for the sample build so relative labels never drift.
final DateTime kDemoNow = DateTime(2026, 12, 6, 14, 18);

/// A five-person Cairo family: home in Maadi, Dad at the office downtown,
/// Omar at university in Giza.
Family buildSampleFamily() {
  const double homeLat = 29.9602;
  const double homeLon = 31.2569;

  final members = <FamilyMember>[
    FamilyMember(
      id: 'nadia',
      name: 'Nadia Moamen',
      phone: '+201001234567',
      relation: 'Mum',
      color: const Color(0xFFC26B4A),
      lat: 29.9606,
      lon: 31.2577,
      placeName: 'Home · Maadi',
      status: MemberStatus.home,
      battery: 82,
      lastSeen: kDemoNow.subtract(const Duration(minutes: 2)),
    ),
    FamilyMember(
      id: 'mahmoud',
      name: 'Mahmoud Moamen',
      phone: '+201140014510',
      relation: 'You',
      color: const Color(0xFF1F6F5C),
      lat: 29.9598,
      lon: 31.2561,
      placeName: 'Home · Maadi',
      status: MemberStatus.home,
      battery: 64,
      lastSeen: kDemoNow.subtract(const Duration(seconds: 20)),
      isMe: true,
    ),
    FamilyMember(
      id: 'layla',
      name: 'Layla Moamen',
      phone: '+201002345678',
      relation: 'Sister',
      color: const Color(0xFF8C6BC4),
      lat: 29.9610,
      lon: 31.2554,
      placeName: 'Home · Maadi',
      status: MemberStatus.home,
      battery: 91,
      lastSeen: kDemoNow.subtract(const Duration(minutes: 5)),
    ),
    FamilyMember(
      id: 'karim',
      name: 'Karim Moamen',
      phone: '+201003456789',
      relation: 'Dad',
      color: const Color(0xFF2F6FA8),
      lat: 30.0452,
      lon: 31.2405,
      placeName: 'Office · Downtown',
      status: MemberStatus.away,
      battery: 47,
      lastSeen: kDemoNow.subtract(const Duration(minutes: 1)),
    ),
    FamilyMember(
      id: 'omar',
      name: 'Omar Moamen',
      phone: '+201004567890',
      relation: 'Brother',
      color: const Color(0xFFC2557A),
      lat: 30.0270,
      lon: 31.2090,
      placeName: 'University · Giza',
      status: MemberStatus.moving,
      battery: 19,
      lastSeen: kDemoNow.subtract(const Duration(minutes: 14)),
      speedKmh: 12,
    ),
  ];

  final activity = <ActivityEvent>[
    ActivityEvent(
      kind: ActivityKind.arrived,
      memberId: 'karim',
      title: 'Karim arrived at Office · Downtown',
      subtitle: 'Ring Road was clear',
      at: DateTime(2026, 12, 6, 9, 12),
    ),
    ActivityEvent(
      kind: ActivityKind.left,
      memberId: 'layla',
      title: 'Layla left home',
      subtitle: 'On the way to school',
      at: DateTime(2026, 12, 6, 8, 5),
    ),
    ActivityEvent(
      kind: ActivityKind.arrived,
      memberId: 'omar',
      title: 'Omar arrived at University · Giza',
      subtitle: 'Campus gate 2',
      at: DateTime(2026, 12, 6, 8, 2),
    ),
    ActivityEvent(
      kind: ActivityKind.arrived,
      memberId: 'nadia',
      title: 'Nadia arrived home',
      subtitle: 'Back from the market',
      at: DateTime(2026, 12, 6, 7, 48),
    ),
    ActivityEvent(
      kind: ActivityKind.lowBattery,
      memberId: 'omar',
      title: "Omar's phone hit 19%",
      subtitle: 'Location updates may slow down',
      at: DateTime(2026, 12, 6, 7, 20),
    ),
    ActivityEvent(
      kind: ActivityKind.left,
      memberId: 'karim',
      title: 'Karim left home',
      subtitle: 'Heading downtown',
      at: DateTime(2026, 12, 5, 7, 35),
    ),
    ActivityEvent(
      kind: ActivityKind.arrived,
      memberId: 'layla',
      title: 'Layla arrived home',
      subtitle: 'After school',
      at: DateTime(2026, 12, 5, 16, 40),
    ),
  ];

  return Family(
    id: 'moamen-family',
    name: 'Moamen family',
    inviteCode: 'BAYTI-7K2M',
    homeLabel: 'Home · Maadi',
    homeLat: homeLat,
    homeLon: homeLon,
    members: members,
    activity: activity,
  );
}
