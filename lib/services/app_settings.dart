import 'dart:convert';

import '../data/key_value_store.dart';

/// User preferences. Every one of these changes real behaviour in
/// [AppController]; none are decorative.
class AppSettings {
  const AppSettings({
    this.shareLocation = true,
    this.whatsappHandoff = true,
    this.updateIntervalSeconds = 30,
    this.lowBatteryThreshold = 20,
  });

  /// When off, this phone stops sending fixes and the family sees it as paused.
  final bool shareLocation;

  /// When on, an SOS opens WhatsApp with the message ready for each member.
  final bool whatsappHandoff;

  /// How often a new fix is written for the family.
  final int updateIntervalSeconds;

  /// Battery level that raises a low-battery row in the family feed.
  final int lowBatteryThreshold;

  AppSettings copyWith({
    bool? shareLocation,
    bool? whatsappHandoff,
    int? updateIntervalSeconds,
    int? lowBatteryThreshold,
  }) {
    return AppSettings(
      shareLocation: shareLocation ?? this.shareLocation,
      whatsappHandoff: whatsappHandoff ?? this.whatsappHandoff,
      updateIntervalSeconds: updateIntervalSeconds ?? this.updateIntervalSeconds,
      lowBatteryThreshold: lowBatteryThreshold ?? this.lowBatteryThreshold,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'shareLocation': shareLocation,
        'whatsappHandoff': whatsappHandoff,
        'updateIntervalSeconds': updateIntervalSeconds,
        'lowBatteryThreshold': lowBatteryThreshold,
      };

  static AppSettings fromJson(Map<String, dynamic> json) {
    return AppSettings(
      shareLocation: json['shareLocation'] as bool? ?? true,
      whatsappHandoff: json['whatsappHandoff'] as bool? ?? true,
      updateIntervalSeconds:
          (json['updateIntervalSeconds'] as num?)?.toInt() ?? 30,
      lowBatteryThreshold: (json['lowBatteryThreshold'] as num?)?.toInt() ?? 20,
    );
  }
}

class SettingsStore {
  SettingsStore(this._store);

  static const String _key = 'bayti.settings';

  final KeyValueStore _store;

  Future<AppSettings> load() async {
    final raw = await _store.read(_key);
    if (raw == null || raw.isEmpty) return const AppSettings();
    return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> save(AppSettings settings) =>
      _store.writeJson(_key, settings.toJson());
}
