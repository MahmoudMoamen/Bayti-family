import 'package:flutter/foundation.dart';

/// How far one member's alert reached them.
enum DeliveryStatus { queued, delivered, opened, failed }

@immutable
class AlertDelivery {
  const AlertDelivery({
    required this.memberId,
    required this.memberName,
    required this.phone,
    required this.status,
    this.detail = '',
  });

  final String memberId;
  final String memberName;
  final String phone;
  final DeliveryStatus status;
  final String detail;

  String get statusLabel {
    switch (status) {
      case DeliveryStatus.queued:
        return 'Sending…';
      case DeliveryStatus.delivered:
        return 'Delivered';
      case DeliveryStatus.opened:
        return 'WhatsApp opened';
      case DeliveryStatus.failed:
        return 'Not delivered';
    }
  }

  AlertDelivery copyWith({DeliveryStatus? status, String? detail}) {
    return AlertDelivery(
      memberId: memberId,
      memberName: memberName,
      phone: phone,
      status: status ?? this.status,
      detail: detail ?? this.detail,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'memberId': memberId,
        'memberName': memberName,
        'phone': phone,
        'status': status.name,
        'detail': detail,
      };

  static AlertDelivery fromJson(Map<String, dynamic> json) {
    return AlertDelivery(
      memberId: json['memberId'] as String? ?? '',
      memberName: json['memberName'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      status: DeliveryStatus.values.firstWhere(
        (status) => status.name == json['status'],
        orElse: () => DeliveryStatus.queued,
      ),
      detail: json['detail'] as String? ?? '',
    );
  }
}

/// A real SOS: written to the family's backend so every other phone sees it.
@immutable
class SosAlert {
  const SosAlert({
    required this.id,
    required this.familyId,
    required this.fromUid,
    required this.fromName,
    required this.placeName,
    required this.message,
    required this.createdAt,
    required this.deliveries,
    this.lat,
    this.lon,
    this.resolvedAt,
    this.resolvedBy,
  });

  final String id;
  final String familyId;
  final String fromUid;
  final String fromName;
  final String placeName;
  final String message;
  final DateTime createdAt;
  final List<AlertDelivery> deliveries;
  final double? lat;
  final double? lon;
  final DateTime? resolvedAt;
  final String? resolvedBy;

  bool get resolved => resolvedAt != null;

  SosAlert copyWith({
    List<AlertDelivery>? deliveries,
    DateTime? resolvedAt,
    String? resolvedBy,
  }) {
    return SosAlert(
      id: id,
      familyId: familyId,
      fromUid: fromUid,
      fromName: fromName,
      placeName: placeName,
      message: message,
      createdAt: createdAt,
      deliveries: deliveries ?? this.deliveries,
      lat: lat,
      lon: lon,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      resolvedBy: resolvedBy ?? this.resolvedBy,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'familyId': familyId,
        'fromUid': fromUid,
        'fromName': fromName,
        'placeName': placeName,
        'message': message,
        'createdAt': createdAt.toIso8601String(),
        'deliveries': deliveries.map((delivery) => delivery.toJson()).toList(),
        'lat': lat,
        'lon': lon,
        'resolvedAt': resolvedAt?.toIso8601String(),
        'resolvedBy': resolvedBy,
      };

  static SosAlert fromJson(Map<String, dynamic> json) {
    return SosAlert(
      id: json['id'] as String? ?? '',
      familyId: json['familyId'] as String? ?? '',
      fromUid: json['fromUid'] as String? ?? '',
      fromName: json['fromName'] as String? ?? '',
      placeName: json['placeName'] as String? ?? '',
      message: json['message'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      deliveries: <AlertDelivery>[
        for (final raw in (json['deliveries'] as List<dynamic>? ?? <dynamic>[]))
          AlertDelivery.fromJson(Map<String, dynamic>.from(raw as Map)),
      ],
      lat: (json['lat'] as num?)?.toDouble(),
      lon: (json['lon'] as num?)?.toDouble(),
      resolvedAt: DateTime.tryParse(json['resolvedAt'] as String? ?? ''),
      resolvedBy: json['resolvedBy'] as String?,
    );
  }
}
