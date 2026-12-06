import 'dart:async';
import 'dart:convert';
import 'dart:math';

import '../models/activity_event.dart';
import '../models/family.dart';
import '../models/family_member.dart';
import '../models/sos_alert.dart';
import 'backend.dart';
import 'key_value_store.dart';

/// Raised for anything the user can fix (wrong invite code, empty family name).
class BackendException implements Exception {
  BackendException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Single-device mode: one family, stored on this phone with shared_preferences.
///
/// Everything the app does is real here except that nobody else's phone sees
/// it - the same code paths run against local storage instead of Firestore.
class LocalBackend implements BaytiBackend {
  LocalBackend(this._store, {Random? random}) : _random = random ?? Random();

  static const String _sessionKey = 'bayti.session';
  static const String _familyPrefix = 'bayti.family.';
  static const String _alertPrefix = 'bayti.alert.';

  final KeyValueStore _store;
  final Random _random;

  final Map<String, Family> _families = <String, Family>{};
  final Map<String, SosAlert> _alerts = <String, SosAlert>{};
  final Map<String, StreamController<Family?>> _familyStreams =
      <String, StreamController<Family?>>{};
  final Map<String, StreamController<SosAlert?>> _alertStreams =
      <String, StreamController<SosAlert?>>{};

  UserProfile? _user;

  @override
  BackendMode get mode => BackendMode.local;

  @override
  String get modeLabel => 'This device';

  @override
  UserProfile? get currentUser => _user;

  @override
  Future<void> init() async {
    final rawFamilies = await _store.readAll(_familyPrefix);
    for (final entry in rawFamilies.entries) {
      final json = jsonDecode(entry.value) as Map<String, dynamic>;
      final family = Family.fromJson(json);
      _families[family.id] = family;
    }
    final rawAlerts = await _store.readAll(_alertPrefix);
    for (final entry in rawAlerts.entries) {
      _alerts[entry.key.substring(_alertPrefix.length)] =
          SosAlert.fromJson(jsonDecode(entry.value) as Map<String, dynamic>);
    }
  }

  @override
  Future<UserProfile?> restoreSession() async {
    final raw = await _store.read(_sessionKey);
    if (raw == null || raw.isEmpty) return null;
    _user = UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    return _user;
  }

  @override
  Future<AuthChallenge> startPhoneSignIn(String phone) async {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 8) {
      throw BackendException('That number looks too short.');
    }
    return AuthChallenge(
      challengeId: 'local:$digits',
      phone: digits,
      localHint: 'Single-device mode: enter any 6-digit code.',
    );
  }

  @override
  Future<UserProfile> confirmPhoneSignIn({
    required String challengeId,
    required String phone,
    required String code,
  }) async {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (code.trim().length != 6) {
      throw BackendException('Enter the 6-digit code.');
    }
    final existing = _user;
    if (existing != null && existing.phone == digits) {
      return existing;
    }
    _user = UserProfile(
      uid: 'local-$digits',
      phone: digits,
      name: '',
      colorValue: 0xFF1F6F5C,
    );
    await _persistSession();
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
    _user = user.copyWith(
      name: name,
      colorValue: colorValue,
      familyId: familyId,
      relation: relation,
      clearFamily: clearFamily,
    );
    await _persistSession();
    final target = _user!.familyId;
    if (target != null) {
      await updateMember(
        familyId: target,
        memberId: user.uid,
        patch: <String, dynamic>{
          if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
          'colorValue': ?colorValue,
          'relation': ?relation,
        },
      );
    }
    return _user!;
  }

  @override
  Future<void> signOut() async {
    _user = null;
    await _store.delete(_sessionKey);
  }

  @override
  Future<Family?> loadFamily(String familyId) async => _families[familyId];

  @override
  Stream<Family?> watchFamily(String familyId) {
    final controller = _familyStreams.putIfAbsent(
      familyId,
      () => StreamController<Family?>.broadcast(),
    );
    final stream = controller.stream;
    scheduleMicrotask(() => _emitFamily(familyId));
    return stream;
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
    final user = _requireUser();
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw BackendException('Give the family a name.');
    }
    final id = 'fam-${_token(10)}';
    final inviteCode = 'BAYTI-${_token(4)}';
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
    final family = Family(
      id: id,
      name: trimmed,
      inviteCode: inviteCode,
      ownerId: user.uid,
      homeLat: lat,
      homeLon: lon,
      homeLabel: homeLabel,
      homeRadiusMeters: radiusMeters,
      members: <FamilyMember>[member],
      activity: <ActivityEvent>[
        ActivityEvent(
          id: _token(12),
          kind: ActivityKind.joined,
          memberId: user.uid,
          memberName: member.name,
          title: '${member.firstName} created $trimmed',
          subtitle: 'Home set to $homeLabel',
          at: DateTime.now(),
        ),
      ],
    );
    _families[id] = family;
    await _persistFamily(family);
    _user = user.copyWith(familyId: id);
    await _persistSession();
    _emitFamily(id);
    return family;
  }

  @override
  Future<Family> joinFamily(String inviteCode) async {
    final user = _requireUser();
    final code = inviteCode.trim().toUpperCase();
    if (code.isEmpty) {
      throw BackendException('Enter the invite code from your family.');
    }
    Family? match;
    for (final family in _families.values) {
      if (family.inviteCode.toUpperCase() == code) match = family;
    }
    if (match == null) {
      throw BackendException('No family found with code $code.');
    }
    if (match.memberById(user.uid) != null) {
      _user = user.copyWith(familyId: match.id);
      await _persistSession();
      _emitFamily(match.id);
      return match;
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
    final updated = match.copyWith(
      members: <FamilyMember>[...match.members, member],
      activity: <ActivityEvent>[
        ActivityEvent(
          id: _token(12),
          kind: ActivityKind.joined,
          memberId: user.uid,
          memberName: member.name,
          title: '${member.firstName} joined ${match.name}',
          subtitle: 'Joined with invite code',
          at: DateTime.now(),
        ),
        ...match.activity,
      ],
    );
    _families[updated.id] = updated;
    await _persistFamily(updated);
    _user = user.copyWith(familyId: updated.id);
    await _persistSession();
    _emitFamily(updated.id);
    return updated;
  }

  @override
  Future<void> updateFamilyHome({
    required String familyId,
    required double lat,
    required double lon,
    required String label,
    required double radiusMeters,
  }) async {
    final family = _requireFamily(familyId);
    final updated = family.copyWith(
      homeLat: lat,
      homeLon: lon,
      homeLabel: label,
      homeRadiusMeters: radiusMeters,
    );
    await _save(updated);
  }

  @override
  Future<void> renameFamily({
    required String familyId,
    required String name,
  }) async {
    final family = _requireFamily(familyId);
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw BackendException('Give the family a name.');
    await _save(family.copyWith(name: trimmed));
  }

  @override
  Future<void> updateMember({
    required String familyId,
    required String memberId,
    required Map<String, dynamic> patch,
  }) async {
    final family = _requireFamily(familyId);
    final members = <FamilyMember>[
      for (final member in family.members)
        if (member.id == memberId)
          FamilyMember.fromJson(<String, dynamic>{
            ...member.toJson(),
            ...patch,
            'id': member.id,
          })
        else
          member,
    ];
    await _save(family.copyWith(members: members));
  }

  @override
  Future<void> logActivity({
    required String familyId,
    required ActivityEvent event,
  }) async {
    final family = _requireFamily(familyId);
    final feed = <ActivityEvent>[event, ...family.activity];
    await _save(
      family.copyWith(
        activity: feed.length > 60 ? feed.sublist(0, 60) : feed,
      ),
    );
  }

  @override
  Future<SosAlert> sendAlert({required SosAlert alert}) async {
    final family = _requireFamily(alert.familyId);
    _alerts[alert.familyId] = alert;
    await _store.writeJson('$_alertPrefix${alert.familyId}', alert.toJson());
    await _save(
      family.copyWith(
        latestAlertId: alert.id,
        activity: <ActivityEvent>[
          ActivityEvent(
            id: _token(12),
            kind: ActivityKind.sos,
            memberId: alert.fromUid,
            memberName: alert.fromName,
            title: '${alert.fromName} sent an SOS',
            subtitle: alert.placeName,
            at: alert.createdAt,
          ),
          ...family.activity,
        ],
      ),
    );
    _emitAlert(alert.familyId);
    return alert;
  }

  @override
  Stream<SosAlert?> watchLatestAlert(String familyId) {
    final controller = _alertStreams.putIfAbsent(
      familyId,
      () => StreamController<SosAlert?>.broadcast(),
    );
    scheduleMicrotask(() => _emitAlert(familyId));
    return controller.stream;
  }

  @override
  Future<void> resolveAlert({
    required String familyId,
    required String alertId,
    required String byUid,
  }) async {
    final alert = _alerts[familyId];
    if (alert == null || alert.id != alertId) return;
    final resolved = alert.copyWith(
      resolvedAt: DateTime.now(),
      resolvedBy: byUid,
    );
    _alerts[familyId] = resolved;
    await _store.writeJson('$_alertPrefix$familyId', resolved.toJson());
    _emitAlert(familyId);
  }

  @override
  Future<void> leaveFamily(String familyId) async {
    final user = _requireUser();
    final family = _families[familyId];
    if (family != null) {
      final members =
          family.members.where((member) => member.id != user.uid).toList();
      if (members.isEmpty) {
        _families.remove(familyId);
        await _store.delete('$_familyPrefix$familyId');
        _emitFamily(familyId);
      } else {
        await _save(family.copyWith(members: members));
      }
    }
    _user = user.copyWith(clearFamily: true);
    await _persistSession();
  }

  @override
  void dispose() {
    for (final controller in _familyStreams.values) {
      controller.close();
    }
    for (final controller in _alertStreams.values) {
      controller.close();
    }
  }

  // --------------------------------------------------------------- internals

  UserProfile _requireUser() {
    final user = _user;
    if (user == null) throw BackendException('Sign in first.');
    return user;
  }

  Family _requireFamily(String familyId) {
    final family = _families[familyId];
    if (family == null) throw BackendException('Family not found.');
    return family;
  }

  Future<void> _save(Family family) async {
    _families[family.id] = family;
    await _persistFamily(family);
    _emitFamily(family.id);
  }

  Future<void> _persistFamily(Family family) =>
      _store.writeJson('$_familyPrefix${family.id}', family.toJson());

  Future<void> _persistSession() async {
    final user = _user;
    if (user == null) return;
    await _store.writeJson(_sessionKey, user.toJson());
  }

  void _emitFamily(String familyId) {
    final controller = _familyStreams[familyId];
    if (controller == null || controller.isClosed) return;
    controller.add(_families[familyId]);
  }

  void _emitAlert(String familyId) {
    final controller = _alertStreams[familyId];
    if (controller == null || controller.isClosed) return;
    controller.add(_alerts[familyId]);
  }

  String _token(int length) {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return List<String>.generate(
      length,
      (_) => alphabet[_random.nextInt(alphabet.length)],
    ).join();
  }
}
