import '../models/activity_event.dart';
import '../models/family.dart';
import '../models/sos_alert.dart';

enum BackendMode { local, firebase }

/// The signed-in user, as stored in the backend.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.phone,
    required this.name,
    required this.colorValue,
    this.familyId,
    this.relation = 'Family',
  });

  final String uid;
  final String phone;
  final String name;
  final int colorValue;
  final String? familyId;
  final String relation;

  bool get hasFamily => familyId != null && familyId!.isNotEmpty;

  UserProfile copyWith({
    String? name,
    int? colorValue,
    String? familyId,
    String? relation,
    bool clearFamily = false,
  }) {
    return UserProfile(
      uid: uid,
      phone: phone,
      name: name ?? this.name,
      colorValue: colorValue ?? this.colorValue,
      familyId: clearFamily ? null : (familyId ?? this.familyId),
      relation: relation ?? this.relation,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'uid': uid,
        'phone': phone,
        'name': name,
        'colorValue': colorValue,
        'familyId': familyId,
        'relation': relation,
      };

  static UserProfile fromJson(Map<String, dynamic> json) {
    return UserProfile(
      uid: json['uid'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      name: json['name'] as String? ?? '',
      colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFF1F6F5C,
      familyId: json['familyId'] as String?,
      relation: json['relation'] as String? ?? 'Family',
    );
  }
}

/// What a phone sign-in attempt produced.
class AuthChallenge {
  const AuthChallenge({
    required this.challengeId,
    required this.phone,
    this.autoSignedIn = false,
    this.autoProfile,
    this.localHint,
  });

  final String challengeId;
  final String phone;

  /// Android can verify silently; when it does, the profile is already here.
  final bool autoSignedIn;
  final UserProfile? autoProfile;

  /// Shown on the code screen in single-device mode.
  final String? localHint;
}

/// Everything the app needs from a family backend.
///
/// [LocalBackend] keeps one family on this device; [FirebaseBackend] shares it
/// across phones. Screens and [AppController] only ever see this interface.
abstract class BaytiBackend {
  BackendMode get mode;

  /// Human label used in Settings, e.g. "This device" or "Firebase · shared".
  String get modeLabel;

  Future<void> init();

  /// Restores a previous session after a restart, or null.
  Future<UserProfile?> restoreSession();

  UserProfile? get currentUser;

  Future<AuthChallenge> startPhoneSignIn(String phone);

  Future<UserProfile> confirmPhoneSignIn({
    required String challengeId,
    required String phone,
    required String code,
  });

  Future<UserProfile> saveProfile({
    String? name,
    int? colorValue,
    String? familyId,
    String? relation,
    bool clearFamily = false,
  });

  Future<void> signOut();

  Future<Family?> loadFamily(String familyId);

  Stream<Family?> watchFamily(String familyId);

  Future<Family> createFamily({
    required String name,
    required double? lat,
    required double? lon,
    required String homeLabel,
    required double radiusMeters,
    required String relation,
  });

  Future<Family> joinFamily(String inviteCode);

  Future<void> updateFamilyHome({
    required String familyId,
    required double lat,
    required double lon,
    required String label,
    required double radiusMeters,
  });

  Future<void> renameFamily({required String familyId, required String name});

  Future<void> updateMember({
    required String familyId,
    required String memberId,
    required Map<String, dynamic> patch,
  });

  Future<void> logActivity({
    required String familyId,
    required ActivityEvent event,
  });

  Future<SosAlert> sendAlert({required SosAlert alert});

  Stream<SosAlert?> watchLatestAlert(String familyId);

  Future<void> resolveAlert({
    required String familyId,
    required String alertId,
    required String byUid,
  });

  Future<void> leaveFamily(String familyId);

  void dispose();
}
