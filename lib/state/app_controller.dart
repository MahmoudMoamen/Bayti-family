import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/backend.dart';
import '../data/local_backend.dart';
import '../services/friendly_errors.dart';
import '../models/activity_event.dart';
import '../models/family.dart';
import '../models/family_member.dart';
import '../models/sos_alert.dart';
import '../services/app_settings.dart';
import '../services/geofence.dart';
import '../services/link_launcher.dart';
import '../services/location_service.dart';
import '../services/whatsapp_alert_service.dart';
import '../theme/app_colors.dart';
import '../utils/time_format.dart';

enum AppPhase { booting, signedOut, onboarding, ready }

enum OnboardingStep { phone, code, profile, family }

enum SosPhase { idle, countdown, sending, sent }

enum MapFilter { everyone, home, out }

/// The app's brain: session, family stream, GPS, SOS and settings.
///
/// Everything here goes through [BaytiBackend], so the same code runs against
/// Firestore (shared between phones) or local storage (one device).
class AppController extends ChangeNotifier {
  AppController({
    required this.backend,
    required this.settingsStore,
    required this.location,
    required this.launcher,
    DateTime Function()? clock,
    this.countdownSeconds = 5,
    this.localFallback,
  }) : _clock = clock ?? DateTime.now;

  /// Swapped for a local backend if Firebase turns out to be unusable, so a
  /// bad config can never leave the user stuck on a failing sign-in screen.
  BaytiBackend backend;

  /// Builds a local backend over the same storage. Null in tests that do not
  /// exercise the fallback.
  final LocalBackend Function()? localFallback;
  final SettingsStore settingsStore;
  final LocationService location;
  final LinkLauncher launcher;
  final int countdownSeconds;
  final DateTime Function() _clock;

  AppPhase phase = AppPhase.booting;
  OnboardingStep step = OnboardingStep.phone;
  AppSettings settings = const AppSettings();
  UserProfile? profile;
  Family? family;

  String pendingPhone = '';
  String challengeId = '';
  String? codeHint;
  String? errorMessage;
  bool busy = false;

  int tabIndex = 0;
  MapFilter filter = MapFilter.everyone;
  String? selectedMemberId;

  Fix? myFix;
  MemberStatus myStatus = MemberStatus.unknown;
  LocationAccess locationAccess = LocationAccess.granted;
  bool locationWatching = false;

  SosPhase sosPhase = SosPhase.idle;
  int countdown = 5;
  DateTime? sosSentAt;
  SosAlert? myAlert;
  SosAlert? incomingAlert;
  List<AlertDelivery> deliveries = <AlertDelivery>[];

  StreamSubscription<Family?>? _familySub;
  StreamSubscription<SosAlert?>? _alertSub;
  StreamSubscription<Fix>? _locationSub;
  Timer? _countdownTimer;
  DateTime? _lastPublishedAt;
  MemberStatus? _lastLoggedStatus;
  bool _disposed = false;

  DateTime now() => _clock();

  bool get onboarded => phase == AppPhase.ready;

  bool get signedIn => profile != null;

  String get modeLabel => backend.modeLabel;

  // ------------------------------------------------------------------ startup

  Future<void> bootstrap() async {
    settings = await settingsStore.load();
    try {
      await backend.init();
      final restored = await backend.restoreSession();
      if (restored == null) {
        _enter(AppPhase.signedOut, OnboardingStep.phone);
        return;
      }
      profile = restored;
      if (restored.name.isEmpty) {
        _enter(AppPhase.onboarding, OnboardingStep.profile);
        return;
      }
      if (!restored.hasFamily) {
        _enter(AppPhase.onboarding, OnboardingStep.family);
        return;
      }
      final loaded = await backend.loadFamily(restored.familyId!);
      if (loaded == null) {
        await backend.saveProfile(clearFamily: true);
        profile = backend.currentUser;
        _enter(AppPhase.onboarding, OnboardingStep.family);
        return;
      }
      await _attachFamily(loaded);
    } on Object catch (error) {
      errorMessage = _messageFor(error);
      _enter(AppPhase.signedOut, OnboardingStep.phone);
    }
    _notify();
  }

  // --------------------------------------------------------------- onboarding

  Future<void> requestCode(String phone) async {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 8) {
      _fail('Enter your phone number, including the area code.');
      return;
    }
    busy = true;
    errorMessage = null;
    _notify();
    try {
      await _startPhoneSignIn(digits);
    } on Object catch (error) {
      if (await _recoverToLocal(error)) {
        try {
          await _startPhoneSignIn(digits);
        } on Object catch (retry) {
          _fail(_messageFor(retry));
        }
      } else {
        _fail(_messageFor(error));
      }
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> confirmCode(String code) async {
    if (code.trim().length != 6) {
      _fail('Enter the 6-digit code.');
      return;
    }
    busy = true;
    errorMessage = null;
    _notify();
    try {
      await _confirmPhoneSignIn(code);
    } on Object catch (error) {
      if (await _recoverToLocal(error)) {
        try {
          await _startPhoneSignIn(pendingPhone);
          await _confirmPhoneSignIn(code);
        } on Object catch (retry) {
          _fail(_messageFor(retry));
        }
      } else {
        _fail(_messageFor(error));
      }
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> resendCode() async {
    if (pendingPhone.isEmpty) return;
    await requestCode(pendingPhone);
  }

  void backToPhone() {
    errorMessage = null;
    step = OnboardingStep.phone;
    _notify();
  }

  Future<void> _startPhoneSignIn(String digits) async {
    final challenge = await backend.startPhoneSignIn(digits);
    pendingPhone = digits;
    if (challenge.autoSignedIn && challenge.autoProfile != null) {
      await _afterSignIn(challenge.autoProfile!);
    } else {
      challengeId = challenge.challengeId;
      codeHint = challenge.localHint;
      phase = AppPhase.onboarding;
      step = OnboardingStep.code;
    }
  }

  Future<void> _confirmPhoneSignIn(String code) async {
    final signedIn = await backend.confirmPhoneSignIn(
      challengeId: challengeId,
      phone: pendingPhone,
      code: code,
    );
    await _afterSignIn(signedIn);
  }

  /// A Firebase build that cannot actually talk to its project is treated as
  /// no Firebase at all: switch to this-device mode and carry on.
  Future<bool> _recoverToLocal(Object error) async {
    if (backend.mode != BackendMode.firebase) return false;
    if (!isConfigurationError(error)) return false;
    final make = localFallback;
    if (make == null) return false;
    final local = make();
    await local.init();
    backend = local;
    debugPrint(
      'Bayti: Firebase rejected this build, continuing on this device: $error',
    );
    return true;
  }

  Future<void> _afterSignIn(UserProfile signedIn) async {
    profile = signedIn;
    if (signedIn.name.isEmpty) {
      _enter(AppPhase.onboarding, OnboardingStep.profile);
      return;
    }
    if (!signedIn.hasFamily) {
      _enter(AppPhase.onboarding, OnboardingStep.family);
      return;
    }
    final loaded = await backend.loadFamily(signedIn.familyId!);
    if (loaded == null) {
      _enter(AppPhase.onboarding, OnboardingStep.family);
      return;
    }
    await _attachFamily(loaded);
  }

  Future<void> completeProfile({required String name, required int colorValue}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      _fail('Tell your family what to call you.');
      return;
    }
    busy = true;
    errorMessage = null;
    _notify();
    try {
      profile = await backend.saveProfile(name: trimmed, colorValue: colorValue);
      step = OnboardingStep.family;
      phase = AppPhase.onboarding;
    } on Object catch (error) {
      _fail(_messageFor(error));
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> updateProfile({required String name, required int colorValue}) async {
    try {
      profile = await backend.saveProfile(name: name, colorValue: colorValue);
      _patchMyMember(<String, dynamic>{'name': name.trim(), 'colorValue': colorValue});
      _notify();
    } on Object catch (error) {
      _fail(_messageFor(error));
      _notify();
    }
  }

  Future<void> createFamily({
    required String name,
    required double radiusMeters,
    String homeLabel = 'Home',
    bool useCurrentPosition = true,
  }) async {
    busy = true;
    errorMessage = null;
    _notify();
    try {
      var fix = myFix;
      if (useCurrentPosition) {
        fix ??= await location.currentFix();
      }
      final created = await backend.createFamily(
        name: name,
        lat: fix?.lat,
        lon: fix?.lon,
        homeLabel: homeLabel,
        radiusMeters: radiusMeters,
        relation: 'Family',
      );
      profile = backend.currentUser ?? profile;
      await _attachFamily(created);
    } on Object catch (error) {
      _fail(_messageFor(error));
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> joinFamily(String inviteCode) async {
    busy = true;
    errorMessage = null;
    _notify();
    try {
      final joined = await backend.joinFamily(inviteCode);
      profile = backend.currentUser ?? profile;
      await _attachFamily(joined);
    } on Object catch (error) {
      _fail(_messageFor(error));
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> _attachFamily(Family loaded) async {
    family = loaded;
    phase = AppPhase.ready;
    tabIndex = 0;
    selectedMemberId = null;
    await _familySub?.cancel();
    _familySub = backend.watchFamily(loaded.id).listen((updated) {
      if (updated == null) return;
      family = updated;
      _notify();
    });
    await _alertSub?.cancel();
    _alertSub = backend.watchLatestAlert(loaded.id).listen(_onAlert);
    await _startLocation();
    _enter(AppPhase.ready, OnboardingStep.family);
  }

  // ------------------------------------------------------------------ session

  Future<void> signOut() async {
    await _stopLocation();
    await _familySub?.cancel();
    await _alertSub?.cancel();
    _familySub = null;
    _alertSub = null;
    await backend.signOut();
    profile = null;
    family = null;
    myFix = null;
    myStatus = MemberStatus.unknown;
    myAlert = null;
    incomingAlert = null;
    pendingPhone = '';
    challengeId = '';
    codeHint = null;
    _lastLoggedStatus = null;
    _enter(AppPhase.signedOut, OnboardingStep.phone);
    _notify();
  }

  Future<void> leaveFamily() async {
    final current = family;
    if (current == null) return;
    await backend.leaveFamily(current.id);
    await _stopLocation();
    await _familySub?.cancel();
    await _alertSub?.cancel();
    profile = backend.currentUser;
    family = null;
    _enter(AppPhase.onboarding, OnboardingStep.family);
    _notify();
  }

  // ----------------------------------------------------------------- location

  Future<void> _startLocation() async {
    if (!settings.shareLocation) {
      locationWatching = false;
      return;
    }
    locationAccess = await location.ensureAccess();
    if (locationAccess != LocationAccess.granted) {
      locationWatching = false;
      return;
    }
    final fix = await location.currentFix();
    if (fix != null) {
      await _handleFix(fix);
    }
    await _locationSub?.cancel();
    _locationSub = location.watch(
      interval: Duration(seconds: settings.updateIntervalSeconds),
      distanceFilterMeters: 25,
    ).listen(_handleFix, onError: (Object _) {});
    locationWatching = true;
    _notify();
  }

  Future<void> _stopLocation() async {
    await _locationSub?.cancel();
    _locationSub = null;
    locationWatching = false;
  }

  Future<void> _handleFix(Fix fix) async {
    myFix = fix;
    final current = family;
    final user = profile;
    if (current == null || user == null) {
      myStatus = statusFrom(
        sharing: settings.shareLocation,
        lat: fix.lat,
        lon: fix.lon,
        fixAt: fix.at,
        homeLat: null,
        homeLon: null,
        homeRadiusMeters: current?.homeRadiusMeters ?? 300,
        speedKmh: fix.speedKmh,
        now: now(),
      );
      _notify();
      return;
    }
    final status = statusFrom(
      sharing: settings.shareLocation,
      lat: fix.lat,
      lon: fix.lon,
      fixAt: fix.at,
      homeLat: current.homeLat,
      homeLon: current.homeLon,
      homeRadiusMeters: current.homeRadiusMeters,
      speedKmh: fix.speedKmh,
      now: now(),
    );
    myStatus = status;
    final label = placeLabel(
      lat: fix.lat,
      lon: fix.lon,
      homeLat: current.homeLat,
      homeLon: current.homeLon,
      homeLabel: current.homeLabel,
      homeRadiusMeters: current.homeRadiusMeters,
    );
    _notify();

    await _logTransition(current, label, status);

    final due = _lastPublishedAt == null ||
        now().difference(_lastPublishedAt!).inSeconds >=
            settings.updateIntervalSeconds;
    if (!due) return;
    _lastPublishedAt = now();
    try {
      await backend.updateMember(
        familyId: current.id,
        memberId: user.uid,
        patch: <String, dynamic>{
          'lat': fix.lat,
          'lon': fix.lon,
          'placeName': label,
          'status': status.name,
          'lastSeen': fix.at.toIso8601String(),
          'speedKmh': fix.speedKmh,
          'sharing': settings.shareLocation,
        },
      );
    } on Object {
      // A failed publish must not break the map; the next fix retries.
    }
  }

  Future<void> _logTransition(Family current, String label, MemberStatus status) async {
    if (status != MemberStatus.home && status != MemberStatus.away) return;
    final previous = _lastLoggedStatus;
    if (previous == status) return;
    _lastLoggedStatus = status;
    if (previous == null) return;
    final user = profile;
    if (user == null) return;
    final name = (family?.me?.name ?? user.name).trim();
    final firstName = name.isEmpty ? 'You' : name.split(RegExp(r'\s+')).first;
    final atHome = status == MemberStatus.home;
    try {
      await backend.logActivity(
        familyId: current.id,
        event: ActivityEvent(
          id: '${user.uid}-${now().millisecondsSinceEpoch}',
          kind: atHome ? ActivityKind.arrived : ActivityKind.left,
          memberId: user.uid,
          memberName: name,
          title: atHome ? '$firstName arrived home' : '$firstName left home',
          subtitle: label,
          at: now(),
        ),
      );
    } on Object {
      // Feed is best-effort.
    }
  }

  Future<void> setShareLocation(bool value) async {
    settings = settings.copyWith(shareLocation: value);
    await settingsStore.save(settings);
    final current = family;
    final user = profile;
    if (value) {
      await _startLocation();
    } else {
      await _stopLocation();
      myStatus = MemberStatus.offline;
    }
    if (current != null && user != null) {
      try {
        await backend.updateMember(
          familyId: current.id,
          memberId: user.uid,
          patch: <String, dynamic>{
            'sharing': value,
            'status': (value ? MemberStatus.unknown : MemberStatus.offline).name,
            'lastSeen': now().toIso8601String(),
          },
        );
        await backend.logActivity(
          familyId: current.id,
          event: ActivityEvent(
            id: '${user.uid}-${now().millisecondsSinceEpoch}',
            kind: ActivityKind.locationPaused,
            memberId: user.uid,
            memberName: family?.me?.name ?? user.name,
            title: value
                ? '${family?.me?.firstName ?? 'You'} resumed sharing location'
                : '${family?.me?.firstName ?? 'You'} paused sharing location',
            subtitle: value
                ? 'The family map is live again'
                : 'Others can no longer see this phone',
            at: now(),
          ),
        );
      } on Object {
        // Settings still applied locally.
      }
    }
    _notify();
  }

  Future<void> setUpdateInterval(int seconds) async {
    settings = settings.copyWith(updateIntervalSeconds: seconds);
    await settingsStore.save(settings);
    if (settings.shareLocation && family != null) {
      await _startLocation();
    }
    _notify();
  }

  Future<void> setLowBatteryThreshold(int percent) async {
    settings = settings.copyWith(lowBatteryThreshold: percent);
    await settingsStore.save(settings);
    _notify();
  }

  Future<void> setWhatsappHandoff(bool value) async {
    settings = settings.copyWith(whatsappHandoff: value);
    await settingsStore.save(settings);
    _notify();
  }

  /// Sets home to wherever this phone is right now.
  Future<bool> setHomeToCurrentPosition({String label = 'Home'}) async {
    final current = family;
    if (current == null) return false;
    busy = true;
    _notify();
    try {
      final fix = await location.currentFix() ?? myFix;
      if (fix == null) {
        _fail('No GPS fix yet. Move somewhere with a clear view of the sky and try again.');
        return false;
      }
      await backend.updateFamilyHome(
        familyId: current.id,
        lat: fix.lat,
        lon: fix.lon,
        label: label,
        radiusMeters: current.homeRadiusMeters,
      );
      myFix = fix;
      final updated = current.copyWith(
        homeLat: fix.lat,
        homeLon: fix.lon,
        homeLabel: label,
      );
      family = updated;
      myStatus = statusFrom(
        sharing: settings.shareLocation,
        lat: fix.lat,
        lon: fix.lon,
        fixAt: fix.at,
        homeLat: fix.lat,
        homeLon: fix.lon,
        homeRadiusMeters: current.homeRadiusMeters,
        speedKmh: fix.speedKmh,
        now: now(),
      );
      _notify();
      return true;
    } on Object catch (error) {
      _fail(_messageFor(error));
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> setHomeRadius(double meters) async {
    final current = family;
    if (current == null) return;
    final lat = current.homeLat ?? myFix?.lat;
    final lon = current.homeLon ?? myFix?.lon;
    if (lat == null || lon == null) {
      _fail('Set home first.');
      return;
    }
    try {
      await backend.updateFamilyHome(
        familyId: current.id,
        lat: lat,
        lon: lon,
        label: current.homeLabel,
        radiusMeters: meters,
      );
      _notify();
    } on Object catch (error) {
      _fail(_messageFor(error));
      _notify();
    }
  }

  Future<void> renameFamily(String name) async {
    final current = family;
    if (current == null) return;
    try {
      await backend.renameFamily(familyId: current.id, name: name);
      _notify();
    } on Object catch (error) {
      _fail(_messageFor(error));
      _notify();
    }
  }

  // --------------------------------------------------------------------- SOS

  void startSos() {
    if (sosPhase == SosPhase.countdown ||
        sosPhase == SosPhase.sending ||
        sosPhase == SosPhase.sent) {
      return;
    }
    sosPhase = SosPhase.countdown;
    countdown = countdownSeconds;
    deliveries = <AlertDelivery>[];
    sosSentAt = null;
    myAlert = null;
    _notify();
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      countdown -= 1;
      if (countdown <= 0) {
        timer.cancel();
        unawaited(_dispatchSos());
      } else {
        _notify();
      }
    });
  }

  Future<void> _dispatchSos() async {
    final current = family;
    final user = profile;
    if (current == null || user == null) return;
    sosPhase = SosPhase.sending;
    _notify();

    final me = current.me;
    final fix = myFix ?? await location.currentFix();
    final place = fix == null
        ? 'Location unavailable'
        : placeLabel(
            lat: fix.lat,
            lon: fix.lon,
            homeLat: current.homeLat,
            homeLon: current.homeLon,
            homeLabel: current.homeLabel,
            homeRadiusMeters: current.homeRadiusMeters,
          );
    final sentAt = now();
    final others = current.members.where((member) => member.id != user.uid).toList();
    final alert = SosAlert(
      id: 'sos-${sentAt.millisecondsSinceEpoch}',
      familyId: current.id,
      fromUid: user.uid,
      fromName: me?.firstName ?? (user.name.isEmpty ? 'You' : user.name),
      placeName: place,
      message: WhatsAppAlert.message(
        fromName: me?.firstName ?? 'A family member',
        place: place,
        timeLabel: clockLabel(sentAt),
      ),
      createdAt: sentAt,
      lat: fix?.lat,
      lon: fix?.lon,
      deliveries: <AlertDelivery>[
        for (final member in others)
          AlertDelivery(
            memberId: member.id,
            memberName: member.name,
            phone: member.phone,
            status: DeliveryStatus.queued,
          ),
      ],
    );

    try {
      await backend.sendAlert(alert: alert);
      myAlert = alert;
      deliveries = <AlertDelivery>[
        for (final delivery in alert.deliveries)
          delivery.copyWith(status: DeliveryStatus.delivered),
      ];
    } on Object catch (error) {
      deliveries = <AlertDelivery>[
        for (final delivery in alert.deliveries)
          delivery.copyWith(
            status: DeliveryStatus.failed,
            detail: _messageFor(error),
          ),
      ];
    }

    if (settings.whatsappHandoff) {
      deliveries = <AlertDelivery>[
        for (final delivery in deliveries)
          if (delivery.status == DeliveryStatus.delivered)
            await _openWhatsApp(delivery, alert.message)
          else
            delivery,
      ];
    }

    sosSentAt = sentAt;
    sosPhase = SosPhase.sent;
    _notify();
  }

  Future<AlertDelivery> _openWhatsApp(AlertDelivery delivery, String message) async {
    if (delivery.phone.replaceAll(RegExp(r'[^0-9]'), '').isEmpty) {
      return delivery.copyWith(detail: 'No phone number saved');
    }
    final opened = await launcher.open(
      WhatsAppAlert.chatLink(phone: delivery.phone, text: message),
    );
    return delivery.copyWith(
      status: opened ? DeliveryStatus.opened : DeliveryStatus.delivered,
      detail: opened ? 'WhatsApp opened with the alert' : '',
    );
  }

  Future<void> cancelSos() async {
    _countdownTimer?.cancel();
    final alert = myAlert;
    sosPhase = SosPhase.idle;
    countdown = countdownSeconds;
    deliveries = <AlertDelivery>[];
    sosSentAt = null;
    myAlert = null;
    _notify();
    if (alert != null) {
      try {
        await backend.resolveAlert(
          familyId: alert.familyId,
          alertId: alert.id,
          byUid: profile?.uid ?? '',
        );
      } on Object {
        // Nothing else to do; the local state is already calm again.
      }
    }
  }

  void _onAlert(SosAlert? alert) {
    if (alert == null) {
      incomingAlert = null;
      _notify();
      return;
    }
    if (alert.resolved) {
      incomingAlert = null;
      _notify();
      return;
    }
    if (alert.fromUid == profile?.uid) {
      myAlert = alert;
      _notify();
      return;
    }
    incomingAlert = alert;
    _notify();
  }

  Future<void> dismissIncomingAlert() async {
    final alert = incomingAlert;
    incomingAlert = null;
    _notify();
    if (alert == null) return;
    try {
      await backend.resolveAlert(
        familyId: family?.id ?? alert.familyId,
        alertId: alert.id,
        byUid: profile?.uid ?? '',
      );
    } on Object {
      // Best effort.
    }
  }

  /// Applies a member patch locally so the UI updates before the stream does.
  void _patchMyMember(Map<String, dynamic> patch) {
    final current = family;
    final user = profile;
    if (current == null || user == null || patch.isEmpty) return;
    family = current.copyWith(
      members: <FamilyMember>[
        for (final member in current.members)
          if (member.id == user.uid)
            FamilyMember.fromJson(<String, dynamic>{
              ...member.toJson(),
              ...patch,
              'id': member.id,
            })
          else
            member,
      ],
    );
  }

  /// Test hook: pull a fix now, exactly as the GPS stream would.
  @visibleForTesting
  Future<void> debugRefreshLocation() async {
    final fix = await location.currentFix();
    if (fix != null) await _handleFix(fix);
  }

  // --------------------------------------------------------------------- view

  List<FamilyMember> get members {
    final current = family;
    if (current == null) return const <FamilyMember>[];
    final user = profile;
    return <FamilyMember>[
      for (final member in current.members)
        if (user != null && member.id == user.uid)
          member.copyWith(
            isMe: true,
            lat: myFix?.lat,
            lon: myFix?.lon,
            status: settings.shareLocation ? myStatus : MemberStatus.offline,
            placeName: myFix == null
                ? (settings.shareLocation
                    ? 'Finding your location…'
                    : 'Sharing paused')
                : placeLabel(
                    lat: myFix!.lat,
                    lon: myFix!.lon,
                    homeLat: current.homeLat,
                    homeLon: current.homeLon,
                    homeLabel: current.homeLabel,
                    homeRadiusMeters: current.homeRadiusMeters,
                  ),
            lastSeen: myFix?.at,
            sharing: settings.shareLocation,
          )
        else
          member,
    ];
  }

  FamilyMember? get me {
    final list = members;
    for (final member in list) {
      if (member.isMe) return member;
    }
    return list.isEmpty ? null : list.first;
  }

  List<ActivityEvent> get activity => family?.activity ?? const <ActivityEvent>[];

  int get homeCount => members.where((member) => member.atHome).length;

  int get outCount => members
      .where((member) => !member.atHome && member.status != MemberStatus.unknown)
      .length;

  FamilyMember? get focusedMember {
    final id = selectedMemberId;
    if (id == null) return me;
    for (final member in members) {
      if (member.id == id) return member;
    }
    return me;
  }

  List<FamilyMember> get visibleMembers {
    switch (filter) {
      case MapFilter.everyone:
        return members;
      case MapFilter.home:
        return members.where((member) => member.atHome).toList();
      case MapFilter.out:
        return members.where((member) => !member.atHome).toList();
    }
  }

  List<FamilyMember> get others =>
      members.where((member) => !member.isMe).toList();

  FamilyMember? memberById(String id) {
    for (final member in members) {
      if (member.id == id) return member;
    }
    return null;
  }

  String? phoneFor(String memberId) => memberById(memberId)?.phone;

  bool get isOwner {
    final current = family;
    final user = profile;
    if (current == null || user == null) return false;
    return current.ownerId == user.uid;
  }

  void setTab(int index) {
    if (tabIndex == index) return;
    tabIndex = index;
    _notify();
  }

  void setFilter(MapFilter value) {
    if (filter == value) return;
    filter = value;
    _notify();
  }

  void selectMember(String? id) {
    selectedMemberId = id;
    _notify();
  }

  void clearError() {
    if (errorMessage == null) return;
    errorMessage = null;
    _notify();
  }

  void _enter(AppPhase nextPhase, OnboardingStep nextStep) {
    phase = nextPhase;
    step = nextStep;
    _notify();
  }

  void _fail(String message) {
    errorMessage = message;
  }

  String _messageFor(Object error) => friendlyMessage(error);

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _countdownTimer?.cancel();
    _locationSub?.cancel();
    _familySub?.cancel();
    _alertSub?.cancel();
    backend.dispose();
    super.dispose();
  }
}

/// Palette used for new avatars.
const List<int> kAvatarColors = <int>[
  0xFF1F6F5C,
  0xFF2F6FA8,
  0xFFC26B4A,
  0xFF8C6BC4,
  0xFFC2557A,
  0xFF3F8F8A,
];

Color avatarColorFor(int value) => Color(value);

int defaultAvatarColor() => AppColors.primary.toARGB32();
