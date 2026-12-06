import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/sample_data.dart';
import '../models/activity_event.dart';
import '../models/family.dart';
import '../models/family_member.dart';
import '../theme/app_colors.dart';

enum SosPhase { idle, countdown, sending, sent }

enum DeliveryStatus { queued, sent, failed }

enum MapFilter { everyone, home, out }

/// One WhatsApp alert and how far it got.
class AlertDelivery {
  AlertDelivery({
    required this.memberName,
    required this.phone,
    this.status = DeliveryStatus.queued,
  });

  final String memberName;
  final String phone;
  DeliveryStatus status;

  String get statusLabel {
    switch (status) {
      case DeliveryStatus.queued:
        return 'Sending…';
      case DeliveryStatus.sent:
        return 'Delivered';
      case DeliveryStatus.failed:
        return 'Not delivered';
    }
  }
}

/// Single source of truth for the sample app. A production build would swap
/// the in-memory family for Firestore streams; the shape stays the same.
class AppState extends ChangeNotifier {
  AppState({required this.family, this.onboarded = true});

  factory AppState.demo({bool onboarded = true}) {
    return AppState(family: buildSampleFamily(), onboarded: onboarded);
  }

  final Family family;

  bool onboarded;
  String pendingPhone = '';
  String displayName = '';
  Color avatarColor = AppColors.primary;

  int tabIndex = 0;
  String? selectedMemberId;
  MapFilter filter = MapFilter.everyone;

  bool whatsappAlerts = true;
  bool sharingLocation = true;

  SosPhase sosPhase = SosPhase.idle;
  int countdown = 5;
  DateTime? sosSentAt;
  final List<AlertDelivery> deliveries = <AlertDelivery>[];

  Timer? _countdownTimer;
  Timer? _deliveryTimer;

  List<FamilyMember> get members => family.members;

  FamilyMember get me => family.me;

  List<ActivityEvent> get activity => family.activity;

  int get homeCount => family.homeCount;

  int get outCount => family.outCount;

  FamilyMember get focusedMember {
    if (selectedMemberId == null) return me;
    return family.memberById(selectedMemberId!);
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

  // ---------------------------------------------------------------- onboarding

  void setPendingPhone(String phone) {
    pendingPhone = phone;
    notifyListeners();
  }

  void completeProfile({required String name, required Color color}) {
    displayName = name.trim().isEmpty ? 'Mahmoud' : name.trim();
    avatarColor = color;
    notifyListeners();
  }

  void finishOnboarding() {
    onboarded = true;
    tabIndex = 0;
    notifyListeners();
  }

  void signOut() {
    onboarded = false;
    tabIndex = 0;
    selectedMemberId = null;
    notifyListeners();
  }

  // --------------------------------------------------------------- navigation

  void setTab(int index) {
    if (tabIndex == index) return;
    tabIndex = index;
    notifyListeners();
  }

  void setFilter(MapFilter value) {
    if (filter == value) return;
    filter = value;
    notifyListeners();
  }

  void setWhatsappAlerts(bool value) {
    if (whatsappAlerts == value) return;
    whatsappAlerts = value;
    notifyListeners();
  }

  void setSharingLocation(bool value) {
    if (sharingLocation == value) return;
    sharingLocation = value;
    notifyListeners();
  }

  void selectMember(String? id) {
    selectedMemberId = id;
    notifyListeners();
  }

  // ---------------------------------------------------------------------- SOS

  void startSos() {
    if (sosPhase == SosPhase.countdown ||
        sosPhase == SosPhase.sending ||
        sosPhase == SosPhase.sent) {
      return;
    }
    sosPhase = SosPhase.countdown;
    countdown = 5;
    deliveries.clear();
    sosSentAt = null;
    notifyListeners();
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      countdown -= 1;
      if (countdown <= 0) {
        timer.cancel();
        _dispatchAlerts();
      } else {
        notifyListeners();
      }
    });
  }

  void cancelSos() {
    _countdownTimer?.cancel();
    _deliveryTimer?.cancel();
    sosPhase = SosPhase.idle;
    countdown = 5;
    deliveries.clear();
    sosSentAt = null;
    notifyListeners();
  }

  Future<void> _dispatchAlerts() async {
    sosPhase = SosPhase.sending;
    deliveries
      ..clear()
      ..addAll(
        members
            .where((member) => !member.isMe)
            .map((member) => AlertDelivery(
                  memberName: member.name,
                  phone: member.phone,
                )),
      );
    notifyListeners();
    for (final delivery in deliveries) {
      await Future<void>.delayed(const Duration(milliseconds: 320));
      delivery.status = DeliveryStatus.sent;
      notifyListeners();
    }
    sosSentAt = kDemoNow;
    sosPhase = SosPhase.sent;
    notifyListeners();
  }

  /// Used by the screenshot harness to render the "sent" state directly.
  @visibleForTesting
  void debugCompleteSos() {
    _countdownTimer?.cancel();
    deliveries
      ..clear()
      ..addAll(
        members
            .where((member) => !member.isMe)
            .map((member) => AlertDelivery(
                  memberName: member.name,
                  phone: member.phone,
                  status: DeliveryStatus.sent,
                )),
      );
    sosSentAt = kDemoNow;
    sosPhase = SosPhase.sent;
    notifyListeners();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _deliveryTimer?.cancel();
    super.dispose();
  }
}
