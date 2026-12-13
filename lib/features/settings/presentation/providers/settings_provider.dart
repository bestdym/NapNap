import 'package:flutter_riverpod/flutter_riverpod.dart';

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
}

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, AppSettings>(
  (ref) => SettingsNotifier(),
);

class SettingsNotifier extends StateNotifier<AppSettings> {
  SettingsNotifier() : super(const AppSettings());

  void setBatterySaverMode(bool value) {
    state = state.copyWith(batterySaverMode: value);
  }

  void setGpsAccuracy(String value) {
    state = state.copyWith(gpsAccuracy: value);
  }

  void setDefaultRingtone(String value) {
    state = state.copyWith(defaultRingtone: value);
  }

  void setDefaultDuration(String value) {
    state = state.copyWith(defaultDuration: value);
  }

  void setVibrateOnAlarm(bool value) {
    state = state.copyWith(vibrateOnAlarm: value);
  }

  void setGradualVolume(bool value) {
    state = state.copyWith(gradualVolume: value);
  }
}
