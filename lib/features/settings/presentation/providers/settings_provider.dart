import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _settingsStorageKey = 'napnap_settings_v1';

class AppSettings {
  const AppSettings({
    this.batterySaverMode = true,
    this.gpsAccuracy = 'Seimbang (Hemat Daya)',
    this.defaultRingtone = 'Morning Sunshine',
    this.defaultDuration = '2 Menit',
    this.vibrateOnAlarm = true,
    this.gradualVolume = true,
  });

  final bool batterySaverMode;
  final String gpsAccuracy;
  final String defaultRingtone;
  final String defaultDuration;
  final bool vibrateOnAlarm;
  final bool gradualVolume;

  AppSettings copyWith({
    bool? batterySaverMode,
    String? gpsAccuracy,
    String? defaultRingtone,
    String? defaultDuration,
    bool? vibrateOnAlarm,
    bool? gradualVolume,
  }) {
    return AppSettings(
      batterySaverMode: batterySaverMode ?? this.batterySaverMode,
      gpsAccuracy: gpsAccuracy ?? this.gpsAccuracy,
      defaultRingtone: defaultRingtone ?? this.defaultRingtone,
      defaultDuration: defaultDuration ?? this.defaultDuration,
      vibrateOnAlarm: vibrateOnAlarm ?? this.vibrateOnAlarm,
      gradualVolume: gradualVolume ?? this.gradualVolume,
    );
  }

  Map<String, dynamic> toJson() => {
        'batterySaverMode': batterySaverMode,
        'gpsAccuracy': gpsAccuracy,
        'defaultRingtone': defaultRingtone,
        'defaultDuration': defaultDuration,
        'vibrateOnAlarm': vibrateOnAlarm,
        'gradualVolume': gradualVolume,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      batterySaverMode: json['batterySaverMode'] as bool? ?? true,
      gpsAccuracy: json['gpsAccuracy'] as String? ?? 'Seimbang (Hemat Daya)',
      defaultRingtone: json['defaultRingtone'] as String? ?? 'Morning Sunshine',
      defaultDuration: json['defaultDuration'] as String? ?? '2 Menit',
      vibrateOnAlarm: json['vibrateOnAlarm'] as bool? ?? true,
      gradualVolume: json['gradualVolume'] as bool? ?? true,
    );
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, AppSettings>(
  (ref) => SettingsNotifier(),
);

class SettingsNotifier extends StateNotifier<AppSettings> {
  SettingsNotifier() : super(const AppSettings()) {
    _loadFromStorage();
  }

  Future<void> _loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_settingsStorageKey);
      if (raw == null) return;

      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      if (mounted) {
        state = AppSettings.fromJson(decoded);
      }
    } catch (_) {}
  }

  Future<void> _saveToStorage(AppSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_settingsStorageKey, jsonEncode(settings.toJson()));
    } catch (_) {}
  }

  void _update(AppSettings next) {
    state = next;
    _saveToStorage(next);
  }

  void setBatterySaverMode(bool value) =>
      _update(state.copyWith(batterySaverMode: value));

  void setGpsAccuracy(String value) =>
      _update(state.copyWith(gpsAccuracy: value));

  void setDefaultRingtone(String value) =>
      _update(state.copyWith(defaultRingtone: value));

  void setDefaultDuration(String value) =>
      _update(state.copyWith(defaultDuration: value));

  void setVibrateOnAlarm(bool value) =>
      _update(state.copyWith(vibrateOnAlarm: value));

  void setGradualVolume(bool value) =>
      _update(state.copyWith(gradualVolume: value));
}
