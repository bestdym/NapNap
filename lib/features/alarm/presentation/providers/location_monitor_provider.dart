import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:napnap/core/services/alarm_audio_service.dart';
import 'package:napnap/core/services/background_service.dart';
import 'package:napnap/core/services/location_service.dart';
import 'package:napnap/core/services/notification_service.dart';
import 'package:napnap/core/services/permission_service.dart';
import 'package:napnap/features/alarm/domain/models/location_alarm.dart';
import 'package:napnap/features/alarm/presentation/providers/alarm_list_provider.dart';
import 'package:napnap/features/settings/presentation/providers/settings_provider.dart';

class LocationMonitorState {
  const LocationMonitorState({
    this.currentPosition,
    this.accessStatus,
    this.isTracking = false,
    this.ringingAlarm,
    this.ringingDistanceMeters,
    this.isTestRing = false,
  });

  final LatLng? currentPosition;
  final LocationAccessStatus? accessStatus;
  final bool isTracking;
  final LocationAlarm? ringingAlarm;
  final double? ringingDistanceMeters;
  final bool isTestRing;

  LocationMonitorState copyWith({
    LatLng? currentPosition,
    LocationAccessStatus? accessStatus,
    bool? isTracking,
    LocationAlarm? ringingAlarm,
    double? ringingDistanceMeters,
    bool? isTestRing,
    bool clearRinging = false,
  }) {
    return LocationMonitorState(
      currentPosition: currentPosition ?? this.currentPosition,
      accessStatus: accessStatus ?? this.accessStatus,
      isTracking: isTracking ?? this.isTracking,
      ringingAlarm: clearRinging ? null : (ringingAlarm ?? this.ringingAlarm),
      ringingDistanceMeters: clearRinging
          ? null
          : (ringingDistanceMeters ?? this.ringingDistanceMeters),
      isTestRing: clearRinging ? false : (isTestRing ?? this.isTestRing),
    );
  }
}

final locationMonitorProvider =
    StateNotifierProvider<LocationMonitorNotifier, LocationMonitorState>(
  (ref) => LocationMonitorNotifier(ref),
);

/// Memantau GPS secara real-time, menghitung jarak ke setiap alarm aktif,
/// menyalakan suara + getar + notifikasi ketika masuk radius geofence,
/// serta menyinkronkan pemantauan latar belakang.
class LocationMonitorNotifier extends StateNotifier<LocationMonitorState> {
  LocationMonitorNotifier(this._ref) : super(const LocationMonitorState()) {
    _lifecycleListener = AppLifecycleListener(
      onResume: () {
        BackgroundTrackingService.setForegroundState(true);
        _ref.read(alarmListProvider.notifier).reloadFromStorage();
      },
      onPause: () {
        BackgroundTrackingService.setForegroundState(false);
      },
      onInactive: () {
        BackgroundTrackingService.setForegroundState(false);
      },
    );

    _ref.listen<AppSettings>(settingsProvider, (previous, next) {
      if (state.isTracking &&
          (previous?.gpsAccuracy != next.gpsAccuracy ||
              previous?.batterySaverMode != next.batterySaverMode)) {
        _startPositionStream();
      }
      if (BackgroundTrackingService.isSupportedPlatform &&
          previous != next) {
        BackgroundTrackingService.syncServiceState(
          hasActiveAlarms: _ref.read(alarmListProvider).any((a) => a.isEnabled),
        );
      }
    });

    _ref.listen<List<LocationAlarm>>(alarmListProvider, (previous, next) {
      final active = state.ringingAlarm;
      if (active != null) {
        final updated = next.where((a) => a.id == active.id).firstOrNull;
        if (updated == null || (!state.isTestRing && !updated.isEnabled)) {
          dismissActiveAlarm();
          return;
        }
      }

      final pos = state.currentPosition;
      if (pos != null) {
        _evaluateGeofences(pos, next);
      }
    });

    if (BackgroundTrackingService.isSupportedPlatform) {
      _bgTriggerSub = FlutterBackgroundService()
          .on('backgroundAlarmTriggered')
          .listen((event) {
        final alarmId = event?['alarmId'] as String?;
        final distance = (event?['distance'] as num?)?.toDouble() ?? 0.0;
        if (alarmId != null) {
          _showBackgroundTriggeredOverlay(alarmId, distance);
        }
      });
    }
  }

  final Ref _ref;
  StreamSubscription<Position>? _positionSub;
  StreamSubscription<Map<String, dynamic>?>? _bgTriggerSub;
  late final AppLifecycleListener _lifecycleListener;

  LocationService get _locationService => _ref.read(locationServiceProvider);
  AlarmAudioService get _audioService => _ref.read(alarmAudioServiceProvider);
  NotificationService get _notificationService =>
      _ref.read(notificationServiceProvider);

  Future<LatLng?> initializeAndTrack() async {
    try {
      if (BackgroundTrackingService.isSupportedPlatform) {
        _notificationService.setOnDismissAction((_) => dismissActiveAlarm());
        await _notificationService.initialize();
        await _ref
            .read(permissionServiceProvider)
            .requestNotificationPermission();
      }
    } catch (_) {}

    LocationAccessStatus status;
    try {
      status = await _locationService.ensureLocationAccess();
    } catch (_) {
      return null;
    }
    if (!mounted) return null;

    state = state.copyWith(accessStatus: status);
    if (status != LocationAccessStatus.granted) {
      return null;
    }

    LatLng? latestPos;
    try {
      final settings = _ref.read(settingsProvider);
      final pos = await _locationService.getCurrentPosition(
        accuracy: _locationService.mapAccuracySetting(settings.gpsAccuracy),
      );
      latestPos = LatLng(pos.latitude, pos.longitude);
      if (mounted) {
        state = state.copyWith(currentPosition: latestPos);
        _evaluateGeofences(latestPos, _ref.read(alarmListProvider));
      }
    } catch (_) {}

    _startPositionStream();

    if (BackgroundTrackingService.isSupportedPlatform) {
      final hasActive = _ref.read(alarmListProvider).any((a) => a.isEnabled);
      await BackgroundTrackingService.syncServiceState(
        hasActiveAlarms: hasActive,
      );
      BackgroundTrackingService.setForegroundState(true);
    }

    return latestPos;
  }

  /// Meminta izin lokasi latar belakang saat pengguna mengaktifkan/menyimpan alarm.
  Future<void> ensureBackgroundPermissionIfNeeded() async {
    if (!BackgroundTrackingService.isSupportedPlatform) return;
    try {
      await _ref
          .read(permissionServiceProvider)
          .requestBackgroundLocationPermission();
    } catch (_) {}
  }

  void _startPositionStream() {
    _positionSub?.cancel();

    final settings = _ref.read(settingsProvider);
    final accuracy = _locationService.mapAccuracySetting(settings.gpsAccuracy);
    final distanceFilter = settings.batterySaverMode ? 25 : 10;

    state = state.copyWith(isTracking: true);

    _positionSub = _locationService
        .watchPosition(
          accuracy: accuracy,
          distanceFilterMeters: distanceFilter,
        )
        .listen(
      (position) {
        if (!mounted) return;
        final latLng = LatLng(position.latitude, position.longitude);
        state = state.copyWith(currentPosition: latLng);
        _evaluateGeofences(latLng, _ref.read(alarmListProvider));
      },
      onError: (_) {
        if (mounted) {
          state = state.copyWith(isTracking: false);
        }
      },
    );
  }

  double? distanceToAlarm(LocationAlarm alarm) {
    final pos = state.currentPosition;
    if (pos == null) return null;
    return _locationService.distanceBetween(
      startLat: pos.latitude,
      startLng: pos.longitude,
      endLat: alarm.latitude,
      endLng: alarm.longitude,
    );
  }

  void _evaluateGeofences(LatLng userPos, List<LocationAlarm> alarms) {
    if (state.ringingAlarm != null) return;

    for (final alarm in alarms) {
      if (!alarm.isEnabled) continue;

      final distance = _locationService.distanceBetween(
        startLat: userPos.latitude,
        startLng: userPos.longitude,
        endLat: alarm.latitude,
        endLng: alarm.longitude,
      );

      if (distance <= alarm.radiusMeters) {
        _triggerAlarm(alarm, distanceMeters: distance, isTest: false);
        break;
      }
    }
  }

  void _showBackgroundTriggeredOverlay(String alarmId, double distance) {
    if (!mounted) return;
    final alarm = _ref
        .read(alarmListProvider)
        .where((a) => a.id == alarmId)
        .firstOrNull;
    if (alarm == null) return;

    state = state.copyWith(
      ringingAlarm: alarm,
      ringingDistanceMeters: distance,
      isTestRing: false,
    );
  }

  Future<void> triggerTestAlarm(LocationAlarm alarm) async {
    final distance = distanceToAlarm(alarm) ?? 0;
    await _triggerAlarm(alarm, distanceMeters: distance, isTest: true);
  }

  Future<void> _triggerAlarm(
    LocationAlarm alarm, {
    required double distanceMeters,
    required bool isTest,
  }) async {
    if (!mounted) return;

    final settings = _ref.read(settingsProvider);
    state = state.copyWith(
      ringingAlarm: alarm,
      ringingDistanceMeters: distanceMeters,
      isTestRing: isTest,
    );

    await _notificationService.showAlarmNotification(alarm);
    await _audioService.startAlarm(
      ringtone: alarm.ringtone,
      durationLabel: alarm.duration,
      vibrate: settings.vibrateOnAlarm,
      gradualVolume: settings.gradualVolume,
      onAutoStop: () {
        if (mounted) {
          dismissActiveAlarm();
        }
      },
    );
  }

  Future<void> dismissActiveAlarm() async {
    final active = state.ringingAlarm;
    final wasTest = state.isTestRing;
    if (active == null && !_audioService.isPlaying) return;

    // Bersihkan state overlay terlebih dahulu agar idempoten saat listener
    // alarmListProvider menerima pembaruan setAlarmEnabled(active.id, false).
    if (mounted) {
      state = state.copyWith(clearRinging: true);
    }

    await _audioService.stopAlarm();
    BackgroundTrackingService.stopAlarmAudio();

    if (active != null) {
      await _notificationService.cancelAlarmNotification(active.id);
      if (!wasTest) {
        _ref.read(alarmListProvider.notifier).setAlarmEnabled(active.id, false);
      }
    }
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    _positionSub?.cancel();
    _bgTriggerSub?.cancel();
    super.dispose();
  }
}
