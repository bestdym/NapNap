import 'package:flutter/material.dart';
import 'package:napnap/core/services/location_service.dart';
import 'package:napnap/core/theme/app_theme.dart';
import 'package:napnap/features/alarm/domain/models/location_alarm.dart';

/// Kartu item alarm lokasi dengan dukungan geser kanan/kiri ala iOS (Tes & Hapus).
class AlarmCard extends StatefulWidget {
  const AlarmCard({
    super.key,
    required this.alarm,
    required this.distanceMeters,
    required this.onTap,
    required this.onToggle,
    required this.onTestAlarm,
    required this.onDelete,
  });

  final LocationAlarm alarm;
  final double? distanceMeters;
  final VoidCallback onTap;
  final VoidCallback onToggle;
  final VoidCallback onTestAlarm;
  final VoidCallback onDelete;

  @override
  State<AlarmCard> createState() => _AlarmCardState();
}

class _AlarmCardState extends State<AlarmCard>
    with SingleTickerProviderStateMixin {
  static const double _actionButtonWidth = 84.0;
  static const double _actionGap = 8.0;
  static const double _revealExtent = _actionButtonWidth + _actionGap;
  static const double _maxOverDrag = 124.0;

  late final AnimationController _snapController;
  Animation<double>? _snapAnimation;
  double _dragOffset = 0.0;

  @override
  void initState() {
    super.initState();
    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(() {
        if (_snapAnimation != null) {
          setState(() {
            _dragOffset = _snapAnimation!.value;
          });
        }
      });
  }

  @override
  void didUpdateWidget(covariant AlarmCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.alarm.id != widget.alarm.id && _dragOffset != 0.0) {
      _snapController.stop();
      _dragOffset = 0.0;
    }
  }

  @override
  void dispose() {
    _snapController.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    _snapController.stop();
    _snapAnimation = Tween<double>(
      begin: _dragOffset,
      end: target,
    ).animate(
      CurvedAnimation(parent: _snapController, curve: Curves.easeOutCubic),
    );
    _snapController
      ..reset()
      ..forward();
  }

  void _onHorizontalDragStart(DragStartDetails details) {
    _snapController.stop();
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    final delta = details.delta.dx;
    final nextRaw = _dragOffset + delta;

    // Gerakan di dalam area normal 1:1; resistansi lembut hanya untuk tarikan berlebih.
    double nextOffset = nextRaw;
    if (nextRaw > _revealExtent && delta > 0) {
      final base = _dragOffset < _revealExtent ? _revealExtent : _dragOffset;
      nextOffset = base + ((nextRaw - base) * 0.35);
    } else if (nextRaw < -_revealExtent && delta < 0) {
      final base = _dragOffset > -_revealExtent ? -_revealExtent : _dragOffset;
      nextOffset = base + ((nextRaw - base) * 0.35);
    }

    setState(() {
      _dragOffset = nextOffset.clamp(-_maxOverDrag, _maxOverDrag);
    });
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    final vx = details.velocity.pixelsPerSecond.dx;
    if (vx > 280) {
      _animateTo(_dragOffset < -12 ? 0.0 : _revealExtent);
      return;
    }
    if (vx < -280) {
      _animateTo(_dragOffset > 12 ? 0.0 : -_revealExtent);
      return;
    }

    if (_dragOffset > _revealExtent * 0.45) {
      _animateTo(_revealExtent);
    } else if (_dragOffset < -_revealExtent * 0.45) {
      _animateTo(-_revealExtent);
    } else {
      _animateTo(0.0);
    }
  }

  void _handleCardTap() {
    if (_dragOffset.abs() > 4.0) {
      _animateTo(0.0);
      return;
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final alarm = widget.alarm;
    final accentColor = Color(alarm.colorValue);
    final leftProgress = (_dragOffset / _revealExtent).clamp(0.0, 1.0);
    final rightProgress = (-_dragOffset / _revealExtent).clamp(0.0, 1.0);

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Stack(
        children: [
          // Aksi Kiri (Geser ke Kanan): Tes Alarm
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: _actionButtonWidth,
            child: IgnorePointer(
              ignoring: leftProgress < 0.25,
              child: Opacity(
                key: ValueKey('swipe_test_action_${alarm.id}'),
                opacity: leftProgress,
                child: Transform.scale(
                  scale: 0.88 + (0.12 * leftProgress),
                  alignment: Alignment.centerLeft,
                  child: _SwipeActionButton(
                    icon: Icons.notifications_active_outlined,
                    label: 'Tes',
                    backgroundColor: AppColors.primary,
                    onTap: () {
                      _animateTo(0.0);
                      widget.onTestAlarm();
                    },
                  ),
                ),
              ),
            ),
          ),

          // Aksi Kanan (Geser ke Kiri): Hapus Alarm
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            width: _actionButtonWidth,
            child: IgnorePointer(
              ignoring: rightProgress < 0.25,
              child: Opacity(
                key: ValueKey('swipe_delete_action_${alarm.id}'),
                opacity: rightProgress,
                child: Transform.scale(
                  scale: 0.88 + (0.12 * rightProgress),
                  alignment: Alignment.centerRight,
                  child: _SwipeActionButton(
                    icon: Icons.delete_outline_rounded,
                    label: 'Hapus',
                    backgroundColor: const Color(0xFFEF4444),
                    onTap: () {
                      _animateTo(0.0);
                      widget.onDelete();
                    },
                  ),
                ),
              ),
            ),
          ),

          // Kartu Utama Alarm (dapat digeser kanan/kiri)
          Transform.translate(
            offset: Offset(_dragOffset, 0),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: _onHorizontalDragStart,
              onHorizontalDragUpdate: _onHorizontalDragUpdate,
              onHorizontalDragEnd: _onHorizontalDragEnd,
              child: Material(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  onTap: _handleCardTap,
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 13, 14, 13),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 11,
                                    height: 11,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: accentColor,
                                        width: 2.2,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${alarm.radiusMeters.round()} m',
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  if (widget.distanceMeters != null) ...[
                                    const SizedBox(width: 8),
                                    Text(
                                      '• ${LocationService.formatDistance(widget.distanceMeters!)} lagi',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_outlined,
                                    size: 15,
                                    color: AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      alarm.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Switch(
                          value: alarm.isEnabled,
                          onChanged: (_) => widget.onToggle(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwipeActionButton extends StatelessWidget {
  const _SwipeActionButton({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: Colors.white),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
