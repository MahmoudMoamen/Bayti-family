import 'package:flutter/foundation.dart';

enum ActivityKind { arrived, left, lowBattery, sos, joined }

@immutable
class ActivityEvent {
  const ActivityEvent({
    required this.kind,
    required this.memberId,
    required this.title,
    required this.subtitle,
    required this.at,
  });

  final ActivityKind kind;
  final String memberId;
  final String title;
  final String subtitle;
  final DateTime at;
}
