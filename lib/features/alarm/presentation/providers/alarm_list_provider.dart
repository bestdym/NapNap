import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:napnap/core/theme/app_theme.dart';
import 'package:napnap/features/alarm/domain/models/location_alarm.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();
const _alarmsStorageKey = 'napnap_saved_alarms_v1';

const _defaultSampleAlarms = [
  LocationAlarm(
    id: 'alarm-1',
    title: 'Jl. Proklamasi Blok M',
    latitude: -6.2058,
    longitude: 106.8422,
    radiusMeters: 200,
    isEnabled: true,
    ringtone: 'Morning Sunshine',
    duration: '2 Menit',
    colorValue: 0xFF1D4ED8,
  ),
  LocationAlarm(
    id: 'alarm-2',
    title: 'Burjo Kahanan',
    latitude: -6.2102,
    longitude: 106.8408,
    radiusMeters: 180,
    isEnabled: false,
    ringtone: 'Twinkle Little Star',
    duration: '1 Menit',
    colorValue: 0xFF8B5CF6,
  ),
  LocationAlarm(
    id: 'alarm-3',
    title: 'Jl. Pertahanan',
    latitude: -6.2078,
    longitude: 106.8495,
    radiusMeters: 250,
    isEnabled: true,
    ringtone: 'Morning Sunshine',
    duration: '5 Menit',
    colorValue: 0xFF9F1239,
  ),
];

final alarmListProvider =
    StateNotifierProvider<AlarmListNotifier, List<LocationAlarm>>(
  (ref) => AlarmListNotifier(),
);

class AlarmListNotifier extends StateNotifier<List<LocationAlarm>> {
  AlarmListNotifier() : super(_defaultSampleAlarms) {
    _loadFromStorage();
  }

  Future<void> _loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_alarmsStorageKey);
      if (raw == null) return;

      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      final loaded = decoded
          .map((e) => LocationAlarm.fromJson(e as Map<String, dynamic>))
          .toList();
      if (mounted) {
        state = loaded;
      }
    } catch (_) {
      // Gunakan data default jika gagal membaca storage.
    }
  }

  Future<void> _saveToStorage(List<LocationAlarm> alarms) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(alarms.map((a) => a.toJson()).toList());
      await prefs.setString(_alarmsStorageKey, encoded);
    } catch (_) {}
  }

  void toggleAlarm(String id) {
    final updated = [
      for (final alarm in state)
        if (alarm.id == id)
          alarm.copyWith(isEnabled: !alarm.isEnabled)
        else
          alarm,
    ];
    state = updated;
    _saveToStorage(updated);
  }

  void setAlarmEnabled(String id, bool enabled) {
    final updated = [
      for (final alarm in state)
        if (alarm.id == id) alarm.copyWith(isEnabled: enabled) else alarm,
    ];
    state = updated;
    _saveToStorage(updated);
  }

  void addAlarm({
    required String title,
    required double latitude,
    required double longitude,
    required double radiusMeters,
    required String ringtone,
    required String duration,
    String note = '',
  }) {
    final accentColor =
        AppColors.alarmAccents[state.length % AppColors.alarmAccents.length];

    final newAlarm = LocationAlarm(
      id: _uuid.v4(),
      title: title.trim().isEmpty ? 'Lokasi Ditandai' : title.trim(),
      latitude: latitude,
      longitude: longitude,
      radiusMeters: radiusMeters,
      isEnabled: true,
      ringtone: ringtone,
      duration: duration,
      note: note.trim(),
      colorValue: accentColor.toARGB32(),
    );

    final updated = [newAlarm, ...state];
    state = updated;
    _saveToStorage(updated);
  }

  void removeAlarm(String id) {
    final updated = state.where((alarm) => alarm.id != id).toList();
    state = updated;
    _saveToStorage(updated);
  }
}
