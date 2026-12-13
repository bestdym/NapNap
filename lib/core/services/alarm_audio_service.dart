import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final alarmAudioServiceProvider = Provider<AlarmAudioService>((ref) {
  final service = AlarmAudioService();
  ref.onDispose(service.dispose);
  return service;
});

/// Mengelola pemutaran suara alarm berulang, volume bertahap, getar, dan timer durasi.
class AlarmAudioService {
  final AudioPlayer _player = AudioPlayer();
  Timer? _volumeRampTimer;
  Timer? _vibrationTimer;
  Timer? _autoStopTimer;
  bool _isPlaying = false;

  bool get isPlaying => _isPlaying;

  String _assetForRingtone(String ringtone) {
    switch (ringtone) {
      case 'Twinkle Little Star':
        return 'audio/twinkle_little_star.wav';
      case 'Morning Sunshine':
      default:
        return 'audio/morning_sunshine.wav';
    }
  }

  Duration _durationFromLabel(String label) {
    switch (label) {
      case '1 Menit':
        return const Duration(minutes: 1);
      case '5 Menit':
        return const Duration(minutes: 5);
      case 'Lainnya':
        return const Duration(minutes: 3);
      case '2 Menit':
      default:
        return const Duration(minutes: 2);
    }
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
      HapticFeedback.heavyImpact();
      _vibrationTimer = Timer.periodic(
        const Duration(milliseconds: 1200),
        (_) => HapticFeedback.heavyImpact(),
      );
    }

    _autoStopTimer = Timer(_durationFromLabel(durationLabel), () async {
      await stopAlarm();
      onAutoStop?.call();
    });
  }

  Future<void> stopAlarm() async {
    _isPlaying = false;
    _volumeRampTimer?.cancel();
    _volumeRampTimer = null;
    _vibrationTimer?.cancel();
    _vibrationTimer = null;
    _autoStopTimer?.cancel();
    _autoStopTimer = null;

    try {
      await _player.stop();
    } catch (_) {}
  }

  void dispose() {
    _volumeRampTimer?.cancel();
    _vibrationTimer?.cancel();
    _autoStopTimer?.cancel();
    _player.dispose();
  }
}
