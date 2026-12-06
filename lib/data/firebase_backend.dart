import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/activity_event.dart';
import '../models/family.dart';
import '../models/family_member.dart';
import '../models/sos_alert.dart';
import 'backend.dart';
import 'firebase_config.dart';
import 'local_backend.dart' show BackendException;

/// Shared mode: Firebase phone auth + Cloud Firestore.
///
/// Layout:
///   users/{uid}                       profile, familyId
///   inviteCodes/{CODE}                -> { familyId }
///   families/{familyId}               name, invite code, home + radius
///   families/{familyId}/members/{uid} one document per member
///   families/{familyId}/activity/{id} the feed
///   families/{familyId}/alerts/{id}   SOS alerts with per-member deliveries
class FirebaseBackend implements BaytiBackend {
  FirebaseBackend({FirebaseAuth? auth, FirebaseFirestore? firestore}) {
    _auth = auth;
    _firestore = firestore;
  }

  FirebaseAuth? _auth;
  FirebaseFirestore? _firestore;
  UserProfile? _user;
  bool _initialised = false;

  FirebaseAuth get _authInstance => _auth ??= FirebaseAuth.instance;
  FirebaseFirestore get _db => _firestore ??= FirebaseFirestore.instance;

  @override
  BackendMode get mode => BackendMode.firebase;

  @override
  String get modeLabel => 'Firebase · shared';

  @override
  UserProfile? get currentUser => _user;

  @override
  Future<void> init() async {
    if (_initialised) return;
    await Firebase.initializeApp(options: FirebaseConfig.options);
    _initialised = true;
  }

  @override
  Future<UserProfile?> restoreSession() async {
    final user = _authInstance.currentUser;
    if (user == null) return null;
    final doc = await _db.collection('users').doc(user.uid).get();
    final data = doc.data();
    if (data == null) {
      _user = UserProfile(
        uid: user.uid,
        phone: (user.phoneNumber ?? '').replaceAll(RegExp(r'[^0-9]'), ''),
        name: '',
        colorValue: 0xFF1F6F5C,
      );
    } else {
      _user = UserProfile.fromJson(<String, dynamic>{...data, 'uid': user.uid});
    }
    return _user;
  }

  @override
  Future<AuthChallenge> startPhoneSignIn(String phone) async {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 8) {
      throw BackendException('That number looks too short.');
    }
    final e164 = '+$digits';
    final completer = Completer<AuthChallenge>();
    await _authInstance.verifyPhoneNumber(
      phoneNumber: e164,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (credential) async {
        try {
          final profile = await _signIn(credential, digits);
          if (!completer.isCompleted) {
            completer.complete(
              AuthChallenge(
                challengeId: '',
                phone: digits,
                autoSignedIn: true,
                autoProfile: profile,
              ),
            );
          }
        } on Object catch (error) {
          if (!completer.isCompleted) {
            completer.completeError(BackendException('$error'));
          }
        }
      },
      verificationFailed: (exception) {
        if (!completer.isCompleted) {
          completer.completeError(
            BackendException(
              exception.message ?? 'That number could not be verified.',
            ),
          );
        }
      },
      codeSent: (verificationId, _) {
        if (!completer.isCompleted) {
          completer.complete(
            AuthChallenge(challengeId: verificationId, phone: digits),
          );
        }
      },
      codeAutoRetrievalTimeout: (verificationId) {
        if (!completer.isCompleted) {
          completer.complete(
            AuthChallenge(challengeId: verificationId, phone: digits),
          );
        }
      },
    );
    return completer.future.timeout(
      const Duration(seconds: 65),
      onTimeout: () => throw BackendException(
        'The SMS took too long. Check the number and try again.',
      ),
    );
  }

  @override
  Future<UserProfile> confirmPhoneSignIn({
    required String challengeId,
    required String phone,
    required String code,
  }) async {
    if (challengeId.isEmpty) {
      throw BackendException('Request a new code.');
    }
    final credential = PhoneAuthProvider.credential(
      verificationId: challengeId,
      smsCode: code.trim(),
    );
    return _signIn(credential, phone.replaceAll(RegExp(r'[^0-9]'), ''));
  }

  Future<UserProfile> _signIn(PhoneAuthCredential credential, String phone) async {
    final result = await _authInstance.signInWithCredential(credential);
    final user = result.user;
    if (user == null) {
      throw BackendException('Sign-in did not complete. Try again.');
    }
    final ref = _db.collection('users').doc(user.uid);
    final doc = await ref.get();
    final data = doc.data();
    final profile = data == null
        ? UserProfile(
            uid: user.uid,
            phone: phone,
            name: '',
            colorValue: 0xFF1F6F5C,
          )
        : UserProfile.fromJson(<String, dynamic>{...data, 'uid': user.uid});
    await ref.set(
      <String, dynamic>{
        'uid': user.uid,
        'phone': profile.phone.isEmpty ? phone : profile.phone,
        'name': profile.name,
        'colorValue': profile.colorValue,
        'familyId': profile.familyId,
        'relation': profile.relation,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    _user = profile.phone.isEmpty ? profile.copyWith() : profile;
    _user = UserProfile(
      uid: profile.uid,
      phone: profile.phone.isEmpty ? phone : profile.phone,
      name: profile.name,
      colorValue: profile.colorValue,
      familyId: profile.familyId,
      relation: profile.relation,
    );
    return _user!;
  }

  @override
  Future<UserProfile> saveProfile({
    String? name,
    int? colorValue,
    String? familyId,
    String? relation,
    bool clearFamily = false,
  }) async {
    final user = _user;
    if (user == null) throw BackendException('Sign in first.');
    final updated = user.copyWith(
      name: name,
      colorValue: colorValue,
      familyId: familyId,
      relation: relation,
      clearFamily: clearFamily,
    );
    _user = updated;
    await _db.collection('users').doc(updated.uid).set(
      <String, dynamic>{
        'name': updated.name,
        'colorValue': updated.colorValue,
        'familyId': updated.familyId,
        'relation': updated.relation,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    final target = updated.familyId;
    if (target != null) {
      await updateMember(
        familyId: target,
        memberId: updated.uid,
        patch: <String, dynamic>{
          if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
          'colorValue': ?colorValue,
          'relation': ?relation,
        },
      );
    }
    return updated;
  }

  @override
  Future<void> signOut() async {
    _user = null;
    await _authInstance.signOut();
  }

  @override
  Future<Family?> loadFamily(String familyId) async {
    final ref = _db.collection('families').doc(familyId);
    final doc = await ref.get();
    final data = doc.data();
    if (data == null) return null;
    final members = await ref.collection('members').get();
    final activity = await ref
        .collection('activity')
        .orderBy('at', descending: true)
        .limit(50)
        .get();
    return _familyFrom(
      familyId,
      data,
      <FamilyMember>[
        for (final doc in members.docs) _memberFrom(doc.id, doc.data()),
      ],
      <ActivityEvent>[
        for (final doc in activity.docs) _activityFrom(doc.id, doc.data()),
      ],
    );
  }

  @override
  Stream<Family?> watchFamily(String familyId) {
    final ref = _db.collection('families').doc(familyId);
    late StreamController<Family?> controller;
    final subs = <StreamSubscription<Object?>>[];
    Map<String, dynamic>? familyData;
    List<FamilyMember> members = const <FamilyMember>[];
    List<ActivityEvent> activity = const <ActivityEvent>[];

    void emit() {
      if (controller.isClosed) return;
      if (familyData == null) {
        controller.add(null);
        return;
      }
      controller.add(_familyFrom(familyId, familyData!, members, activity));
    }

    controller = StreamController<Family?>(
      onListen: () {
        subs.add(
          ref.snapshots().listen((snapshot) {
            familyData = snapshot.data();
            emit();
          }),
        );
        subs.add(
          ref.collection('members').snapshots().listen((snapshot) {
            members = <FamilyMember>[
              for (final doc in snapshot.docs) _memberFrom(doc.id, doc.data()),
            ];
            emit();
          }),
        );
        subs.add(
          ref
              .collection('activity')
              .orderBy('at', descending: true)
              .limit(50)
              .snapshots()
              .listen((snapshot) {
            activity = <ActivityEvent>[
              for (final doc in snapshot.docs)
                _activityFrom(doc.id, doc.data()),
            ];
            emit();
          }),
        );
      },
      onCancel: () async {
        for (final sub in subs) {
          await sub.cancel();
        }
      },
    );
    return controller.stream;
  }

  @override
  Future<Family> createFamily({
    required String name,
    required double? lat,
    required double? lon,
    required String homeLabel,
    required double radiusMeters,
    required String relation,
  }) async {
    final user = _user;
    if (user == null) throw BackendException('Sign in first.');
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw BackendException('Give the family a name.');

    final familyRef = _db.collection('families').doc();
    final code = await _freshInviteCode();
    final member = FamilyMember(
      id: user.uid,
      name: user.name.isEmpty ? 'You' : user.name,
      phone: user.phone,
      relation: relation,
      colorValue: user.colorValue,
      lat: lat,
      lon: lon,
      placeName: homeLabel,
      status: MemberStatus.unknown,
      lastSeen: DateTime.now(),
      role: 'owner',
    );
    final batch = _db.batch();
    batch.set(familyRef, <String, dynamic>{
      'name': trimmed,
      'inviteCode': code,
      'ownerId': user.uid,
      'homeLat': lat,
      'homeLon': lon,
      'homeLabel': homeLabel,
      'homeRadiusMeters': radiusMeters,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(
      familyRef.collection('members').doc(user.uid),
      _memberMap(member),
    );
    batch.set(_db.collection('inviteCodes').doc(code), <String, dynamic>{
      'familyId': familyRef.id,
      'ownerId': user.uid,
    });
    batch.set(
      familyRef.collection('activity').doc(),
      _activityMap(
        ActivityEvent(
          id: '',
          kind: ActivityKind.joined,
          memberId: user.uid,
          memberName: member.name,
          title: '${member.firstName} created $trimmed',
          subtitle: 'Home set to $homeLabel',
          at: DateTime.now(),
        ),
      ),
    );
    await batch.commit();

    _user = user.copyWith(familyId: familyRef.id);
    await saveProfile(familyId: familyRef.id, relation: relation);

    return Family(
      id: familyRef.id,
      name: trimmed,
      inviteCode: code,
      ownerId: user.uid,
      homeLat: lat,
      homeLon: lon,
      homeLabel: homeLabel,
      homeRadiusMeters: radiusMeters,
      members: <FamilyMember>[member],
    );
  }

  @override
  Future<Family> joinFamily(String inviteCode) async {
    final user = _user;
    if (user == null) throw BackendException('Sign in first.');
    final code = inviteCode.trim().toUpperCase();
    if (code.isEmpty) {
      throw BackendException('Enter the invite code from your family.');
    }
    final codeDoc = await _db.collection('inviteCodes').doc(code).get();
    final familyId = codeDoc.data()?['familyId'] as String?;
    if (familyId == null) {
      throw BackendException('No family found with code $code.');
    }
    final family = await loadFamily(familyId);
    if (family == null) {
      throw BackendException('That family no longer exists.');
    }
    final member = FamilyMember(
      id: user.uid,
      name: user.name.isEmpty ? 'You' : user.name,
      phone: user.phone,
      relation: user.relation,
      colorValue: user.colorValue,
      lat: null,
      lon: null,
      placeName: 'Location not shared yet',
      status: MemberStatus.unknown,
      lastSeen: DateTime.now(),
    );
    await _db
        .collection('families')
        .doc(familyId)
        .collection('members')
        .doc(user.uid)
        .set(_memberMap(member), SetOptions(merge: true));
    await _db
        .collection('families')
        .doc(familyId)
        .collection('activity')
        .doc()
        .set(
      _activityMap(
        ActivityEvent(
          id: '',
          kind: ActivityKind.joined,
          memberId: user.uid,
          memberName: member.name,
          title: '${member.firstName} joined ${family.name}',
          subtitle: 'Joined with invite code',
          at: DateTime.now(),
        ),
      ),
    );
    await saveProfile(familyId: familyId);
    return family.copyWith(
      members: <FamilyMember>[...family.members, member],
    );
  }

  @override
  Future<void> updateFamilyHome({
    required String familyId,
    required double lat,
    required double lon,
    required String label,
    required double radiusMeters,
  }) async {
    await _db.collection('families').doc(familyId).set(
      <String, dynamic>{
        'homeLat': lat,
        'homeLon': lon,
        'homeLabel': label,
        'homeRadiusMeters': radiusMeters,
        'homeUpdatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> renameFamily({
    required String familyId,
    required String name,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw BackendException('Give the family a name.');
    await _db
        .collection('families')
        .doc(familyId)
        .set(<String, dynamic>{'name': trimmed}, SetOptions(merge: true));
  }

  @override
  Future<void> updateMember({
    required String familyId,
    required String memberId,
    required Map<String, dynamic> patch,
  }) async {
    if (patch.isEmpty) return;
    await _db
        .collection('families')
        .doc(familyId)
        .collection('members')
        .doc(memberId)
        .set(<String, dynamic>{
      ...patch,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> logActivity({
    required String familyId,
    required ActivityEvent event,
  }) async {
    await _db
        .collection('families')
        .doc(familyId)
        .collection('activity')
        .doc()
        .set(_activityMap(event));
  }

  @override
  Future<SosAlert> sendAlert({required SosAlert alert}) async {
    await _db
        .collection('families')
        .doc(alert.familyId)
        .collection('alerts')
        .doc(alert.id)
        .set(<String, dynamic>{
      'fromUid': alert.fromUid,
      'fromName': alert.fromName,
      'placeName': alert.placeName,
      'message': alert.message,
      'lat': alert.lat,
      'lon': alert.lon,
      'createdAt': FieldValue.serverTimestamp(),
      'createdAtClient': alert.createdAt.toIso8601String(),
      'deliveries': <String, dynamic>{
        for (final delivery in alert.deliveries)
          delivery.memberId: <String, dynamic>{
            'memberName': delivery.memberName,
            'phone': delivery.phone,
            'status': delivery.status.name,
            'detail': delivery.detail,
          },
      },
      'resolvedAt': null,
      'resolvedBy': null,
    });
    await _db.collection('families').doc(alert.familyId).set(
      <String, dynamic>{'latestAlertId': alert.id},
      SetOptions(merge: true),
    );
    await logActivity(
      familyId: alert.familyId,
      event: ActivityEvent(
        id: '',
        kind: ActivityKind.sos,
        memberId: alert.fromUid,
        memberName: alert.fromName,
        title: '${alert.fromName} sent an SOS',
        subtitle: alert.placeName,
        at: alert.createdAt,
      ),
    );
    return alert;
  }

  @override
  Stream<SosAlert?> watchLatestAlert(String familyId) {
    return _db
        .collection('families')
        .doc(familyId)
        .collection('alerts')
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) return null;
      final doc = snapshot.docs.first;
      return _alertFrom(doc.id, doc.data());
    });
  }

  @override
  Future<void> resolveAlert({
    required String familyId,
    required String alertId,
    required String byUid,
  }) async {
    await _db
        .collection('families')
        .doc(familyId)
        .collection('alerts')
        .doc(alertId)
        .set(<String, dynamic>{
      'resolvedAt': FieldValue.serverTimestamp(),
      'resolvedBy': byUid,
    }, SetOptions(merge: true));
  }

  @override
  Future<void> leaveFamily(String familyId) async {
    final user = _user;
    if (user == null) return;
    await _db
        .collection('families')
        .doc(familyId)
        .collection('members')
        .doc(user.uid)
        .delete();
    await saveProfile(clearFamily: true);
  }

  @override
  void dispose() {}

  // --------------------------------------------------------------- internals

  Future<String> _freshInviteCode() async {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    for (var attempt = 0; attempt < 8; attempt++) {
      final buffer = StringBuffer('BAYTI-');
      final seed = DateTime.now().microsecondsSinceEpoch + attempt;
      for (var i = 0; i < 4; i++) {
        buffer.write(alphabet[(seed >> (i * 5)) % alphabet.length]);
      }
      final code = buffer.toString();
      final doc = await _db.collection('inviteCodes').doc(code).get();
      if (!doc.exists) return code;
    }
    throw BackendException('Could not create an invite code. Try again.');
  }

  Family _familyFrom(
    String id,
    Map<String, dynamic> data,
    List<FamilyMember> members,
    List<ActivityEvent> activity,
  ) {
    return Family(
      id: id,
      name: data['name'] as String? ?? 'My family',
      inviteCode: data['inviteCode'] as String? ?? '',
      ownerId: data['ownerId'] as String? ?? '',
      homeLat: (data['homeLat'] as num?)?.toDouble(),
      homeLon: (data['homeLon'] as num?)?.toDouble(),
      homeLabel: data['homeLabel'] as String? ?? 'Home',
      homeRadiusMeters: (data['homeRadiusMeters'] as num?)?.toDouble() ?? 300,
      members: members,
      activity: activity,
      latestAlertId: data['latestAlertId'] as String?,
    );
  }

  FamilyMember _memberFrom(String id, Map<String, dynamic> data) {
    return FamilyMember.fromJson(<String, dynamic>{
      ...data,
      'id': id,
      'lastSeen': _dateString(data['lastSeen']),
    });
  }

  ActivityEvent _activityFrom(String id, Map<String, dynamic> data) {
    return ActivityEvent.fromJson(<String, dynamic>{
      ...data,
      'id': id,
      'at': _dateString(data['at']),
    });
  }

  SosAlert _alertFrom(String id, Map<String, dynamic> data) {
    final deliveries = <AlertDelivery>[];
    final raw = data['deliveries'];
    if (raw is Map) {
      for (final entry in raw.entries) {
        final value = entry.value;
        if (value is Map) {
          deliveries.add(
            AlertDelivery.fromJson(<String, dynamic>{
              ...Map<String, dynamic>.from(value),
              'memberId': '${entry.key}',
            }),
          );
        }
      }
    }
    return SosAlert(
      id: id,
      familyId: '',
      fromUid: data['fromUid'] as String? ?? '',
      fromName: data['fromName'] as String? ?? '',
      placeName: data['placeName'] as String? ?? '',
      message: data['message'] as String? ?? '',
      createdAt: _date(data['createdAt']) ??
          DateTime.tryParse(data['createdAtClient'] as String? ?? '') ??
          DateTime.now(),
      deliveries: deliveries,
      lat: (data['lat'] as num?)?.toDouble(),
      lon: (data['lon'] as num?)?.toDouble(),
      resolvedAt: _date(data['resolvedAt']),
      resolvedBy: data['resolvedBy'] as String?,
    );
  }

  Map<String, dynamic> _memberMap(FamilyMember member) => <String, dynamic>{
        'name': member.name,
        'phone': member.phone,
        'relation': member.relation,
        'colorValue': member.colorValue,
        'lat': member.lat,
        'lon': member.lon,
        'placeName': member.placeName,
        'status': member.status.name,
        'lastSeen': Timestamp.fromDate(member.lastSeen ?? DateTime.now()),
        'battery': member.battery,
        'speedKmh': member.speedKmh,
        'sharing': member.sharing,
        'role': member.role,
      };

  Map<String, dynamic> _activityMap(ActivityEvent event) => <String, dynamic>{
        'kind': event.kind.name,
        'memberId': event.memberId,
        'memberName': event.memberName,
        'title': event.title,
        'subtitle': event.subtitle,
        'at': Timestamp.fromDate(event.at),
      };

  static DateTime? _date(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return null;
  }

  static String? _dateString(Object? value) => _date(value)?.toIso8601String();
}
