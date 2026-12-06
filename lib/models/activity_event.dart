import 'package:flutter/foundation.dart';

enum ActivityKind { arrived, left, lowBattery, sos, joined, locationPaused }

/// One row in the family feed.
@immutable
class ActivityEvent {
  const ActivityEvent({
    required this.id,
    required this.kind,
    required this.memberId,
    required this.memberName,
    required this.title,
    required this.subtitle,
    required this.at,
  });

  final String id;
  final ActivityKind kind;
  final String memberId;
  final String memberName;
  final String title;
  final String subtitle;
  final DateTime at;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'kind': kind.name,
        'memberId': memberId,
        'memberName': memberName,
        'title': title,
        'subtitle': subtitle,
        'at': at.toIso8601String(),
      };

  static ActivityEvent fromJson(Map<String, dynamic> json) {
    return ActivityEvent(
      id: json['id'] as String? ?? '',
      kind: ActivityKind.values.firstWhere(
        (kind) => kind.name == json['kind'],
        orElse: () => ActivityKind.joined,
      ),
      memberId: json['memberId'] as String? ?? '',
      memberName: json['memberName'] as String? ?? '',
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      at: DateTime.tryParse(json['at'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
