import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final alarmAudioServiceProvider = Provider<AlarmAudioService>((ref) {
  final service = AlarmAudioService();
  ref.onDispose(service.dispose);
  return service;
});

/// Mengelola pemutaran suara alarm berulang, pratinjau nada, volume bertahap, getar, dan timer durasi.
class AlarmAudioService {
  static final AudioContext _alarmAudioContext = AudioContext(
    android: const AudioContextAndroid(
      stayAwake: true,
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.alarm,
      audioFocus: AndroidAudioFocus.gainTransient,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.playback,
      options: {AVAudioSessionOptions.duckOthers},
    ),
  );

  final AudioPlayer _player = AudioPlayer();
  Timer? _volumeRampTimer;
  Timer? _vibrationTimer;
  Timer? _autoStopTimer;
  Timer? _previewTimer;
  bool _isPlaying = false;
  bool _isPreviewing = false;
  bool _audioContextConfigured = false;

  bool get isPlaying => _isPlaying;
  bool get isPreviewing => _isPreviewing;

  String _assetForRingtone(String ringtone) {
    switch (ringtone) {
      case 'Twinkle Little Star':
        return 'audio/twinkle_little_star.wav';
      case 'Morning Sunshine':
      default:
        return 'audio/morning_sunshine.wav';
    }
  }

  /// Mengubah label durasi (mis. `'2 Menit'`, `'10 Menit'`, `'Lainnya'`) ke `Duration`.
  static Duration durationFromLabel(String label) {
    final trimmed = label.trim();
    if (trimmed == 'Lainnya') {
      return const Duration(minutes: 3);
    }
    final match = RegExp(r'(\d+)').firstMatch(trimmed);
    if (match != null) {
      final value = int.tryParse(match.group(1) ?? '');
      if (value != null && value > 0) {
        if (trimmed.toLowerCase().contains('detik')) {
          return Duration(seconds: value);
        }
        return Duration(minutes: value);
      }
    }
    return const Duration(minutes: 2);
  }

  Future<void> _ensureAudioContext() async {
    if (_audioContextConfigured) return;
    _audioContextConfigured = true;
    try {
      await _player.setAudioContext(_alarmAudioContext);
    } catch (_) {}
  }

  Future<void> startAlarm({
    required String ringtone,
    required String durationLabel,
    required bool vibrate,
    required bool gradualVolume,
    VoidCallback? onAutoStop,
  }) async {
    await stopAlarm();
    _isPlaying = true;

    try {
      await _ensureAudioContext();
      await _player.setReleaseMode(ReleaseMode.loop);

      double currentVolume = gradualVolume ? 0.2 : 1.0;
      await _player.setVolume(currentVolume);
      await _player.play(AssetSource(_assetForRingtone(ringtone)));

      if (gradualVolume) {
        _volumeRampTimer = Timer.periodic(
          const Duration(milliseconds: 800),
          (timer) async {
            currentVolume = (currentVolume + 0.1).clamp(0.2, 1.0);
            try {
              await _player.setVolume(currentVolume);
            } catch (_) {}
            if (currentVolume >= 1.0) {
              timer.cancel();
            }
          },
        );
      }
    } catch (_) {
      // Tetap lanjutkan getar/notifikasi jika audio gagal di platform tertentu.
    }

    if (vibrate) {
      _triggerVibrationPulse();
      _vibrationTimer = Timer.periodic(
        const Duration(milliseconds: 1200),
        (_) => _triggerVibrationPulse(),
      );
    }

    _autoStopTimer = Timer(durationFromLabel(durationLabel), () async {
      await stopAlarm();
      onAutoStop?.call();
    });
  }

  void _triggerVibrationPulse() {
    HapticFeedback.vibrate();
    HapticFeedback.heavyImpact();
  }

  Future<void> previewRingtone(
    String ringtone, {
    VoidCallback? onFinished,
  }) async {
    if (_isPlaying) return;
    await stopPreview();
    _isPreviewing = true;

    try {
      await _ensureAudioContext();
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.setVolume(0.75);
      await _player.play(AssetSource(_assetForRingtone(ringtone)));
    } catch (_) {}

    _previewTimer = Timer(const Duration(seconds: 4), () async {
      await stopPreview();
      onFinished?.call();
    });
  }

  Future<void> stopPreview() async {
    if (!_isPreviewing) return;
    _isPreviewing = false;
    _previewTimer?.cancel();
    _previewTimer = null;
    if (!_isPlaying) {
      try {
        await _player.stop();
      } catch (_) {}
    }
  }

  Future<void> stopAlarm() async {
    _isPlaying = false;
    _isPreviewing = false;
    _volumeRampTimer?.cancel();
    _volumeRampTimer = null;
    _vibrationTimer?.cancel();
    _vibrationTimer = null;
    _autoStopTimer?.cancel();
    _autoStopTimer = null;
    _previewTimer?.cancel();
    _previewTimer = null;

    try {
      await _player.stop();
    } catch (_) {}
  }

  void dispose() {
    _volumeRampTimer?.cancel();
    _vibrationTimer?.cancel();
    _autoStopTimer?.cancel();
    _previewTimer?.cancel();
    _player.dispose();
  }
}
