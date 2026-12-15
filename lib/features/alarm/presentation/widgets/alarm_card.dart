import 'package:flutter/material.dart';
import 'package:napnap/core/services/location_service.dart';
import 'package:napnap/core/theme/app_theme.dart';
import 'package:napnap/features/alarm/domain/models/location_alarm.dart';

/// Kartu item alarm lokasi pada daftar alarm.
class AlarmCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final accentColor = Color(alarm.colorValue);

    return Material(
      color: AppColors.cardSurface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 13, 8, 13),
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
                        if (distanceMeters != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            '• ${LocationService.formatDistance(distanceMeters!)} lagi',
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
              Switch(
                value: alarm.isEnabled,
                onChanged: (_) => onToggle(),
              ),
              PopupMenuButton<String>(
                icon: const Icon(
                  Icons.more_vert_rounded,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                padding: EdgeInsets.zero,
                onSelected: (value) {
                  if (value == 'test') {
                    onTestAlarm();
                  } else if (value == 'delete') {
                    onDelete();
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'test',
                    child: Row(
                      children: [
                        Icon(Icons.notifications_active_outlined, size: 18),
                        SizedBox(width: 8),
                        Text('Tes Alarm'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: Colors.redAccent,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Hapus',
                          style: TextStyle(color: Colors.redAccent),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
