import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:napnap/core/services/location_service.dart';
import 'package:napnap/core/theme/app_theme.dart';
import 'package:napnap/features/alarm/domain/models/location_alarm.dart';

/// Overlay global dengan frosted backdrop, animasi pulse, dan tombol Matikan / Tunda
/// yang tampil di semua halaman maupun di atas lock screen saat alarm berbunyi.
class AlarmRingingOverlay extends StatefulWidget {
  const AlarmRingingOverlay({
    super.key,
    required this.alarm,
    required this.distanceMeters,
    required this.isTest,
    required this.onDismiss,
    this.onSnooze,
  });

  final LocationAlarm alarm;
  final double? distanceMeters;
  final bool isTest;
  final VoidCallback onDismiss;
  final VoidCallback? onSnooze;

  @override
  State<AlarmRingingOverlay> createState() => _AlarmRingingOverlayState();
}

class _AlarmRingingOverlayState extends State<AlarmRingingOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final alarm = widget.alarm;
    final accentColor = Color(alarm.colorValue);

    return PopScope(
      canPop: false,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Material(
          color: AppColors.ink.withValues(alpha: 0.52),
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxWidth: 360),
                  padding: const EdgeInsets.all(26),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: AppColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.ink.withValues(alpha: 0.2),
                        blurRadius: 32,
                        offset: const Offset(0, 14),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Animated pulsing concentric halo icon
                      AnimatedBuilder(
                        animation: _pulseController,
                        builder: (context, child) {
                          final t = Curves.easeInOut
                              .transform(_pulseController.value);
                          final outerSize = 80.0 + (t * 14.0);
                          return SizedBox(
                            width: 96,
                            height: 96,
                            child: Center(
                              child: Container(
                                width: outerSize,
                                height: outerSize,
                                decoration: BoxDecoration(
                                  color: accentColor.withValues(
                                    alpha: 0.12 - (t * 0.05),
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: child,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.16),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.notifications_active_rounded,
                            size: 30,
                            color: accentColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          widget.isTest ? 'SIMULASI ALARM' : 'ANDA SUDAH DEKAT',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        alarm.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.distanceMeters != null && !widget.isTest
                            ? 'Jarak ${LocationService.formatDistance(widget.distanceMeters!)} • Radius ${alarm.radiusMeters.round()} m'
                            : 'Radius ${alarm.radiusMeters.round()} m • ${alarm.ringtone}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (alarm.note.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.pageBackground,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.notes_rounded,
                                size: 16,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  alarm.note,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          onPressed: widget.onDismiss,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.ink,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                            ),
                          ),
                          child: const Text('Matikan Alarm'),
                        ),
                      ),
                      if (widget.onSnooze != null) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: TextButton.icon(
                            onPressed: widget.onSnooze,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.textSecondary,
                              backgroundColor: AppColors.pageBackground,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            icon: const Icon(Icons.snooze_rounded, size: 18),
                            label: const Text('Tunda 2 Menit'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
