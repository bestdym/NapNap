import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:napnap/core/services/location_service.dart';
import 'package:napnap/core/theme/app_theme.dart';
import 'package:napnap/core/widgets/minimal_widgets.dart';
import 'package:napnap/features/alarm/domain/models/location_alarm.dart';

/// Kartu pratinjau kontekstual di atas bottom sheet (alarm terpilih, titik pin baru, atau status GPS).
class MapHudCard extends StatelessWidget {
  const MapHudCard({
    super.key,
    required this.isTracking,
    required this.hasUserPosition,
    required this.selectedAlarm,
    required this.selectedAlarmDistance,
    required this.pickedPoint,
    required this.pickedPlaceName,
    required this.isResolvingPlace,
    required this.onToggleSelectedAlarm,
    required this.onTestSelectedAlarm,
    required this.onEditSelectedAlarm,
    required this.onClearSelection,
    required this.onCreateAlarmAtPickedPoint,
  });

  final bool isTracking;
  final bool hasUserPosition;
  final LocationAlarm? selectedAlarm;
  final double? selectedAlarmDistance;
  final LatLng? pickedPoint;
  final String? pickedPlaceName;
  final bool isResolvingPlace;
  final ValueChanged<String> onToggleSelectedAlarm;
  final ValueChanged<LocationAlarm> onTestSelectedAlarm;
  final ValueChanged<LocationAlarm> onEditSelectedAlarm;
  final VoidCallback onClearSelection;
  final ValueChanged<LatLng> onCreateAlarmAtPickedPoint;

  @override
  Widget build(BuildContext context) {
    if (selectedAlarm != null) {
      return _buildSelectedAlarmCard(selectedAlarm!);
    }
    if (pickedPoint != null) {
      return _buildPickedPointCard(pickedPoint!);
    }
    return _buildIdleHintPill();
  }

  Widget _buildSelectedAlarmCard(LocationAlarm alarm) {
    final accentColor = Color(alarm.colorValue);
    final distanceSuffix = selectedAlarmDistance != null
        ? ' • ${LocationService.formatDistance(selectedAlarmDistance!)} lagi'
        : '';

    return GlassSurface(
      key: ValueKey('map_selected_alarm_card_${alarm.id}'),
      borderRadius: 18,
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      child: Row(
        children: [
          Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(
              color: alarm.isEnabled
                  ? accentColor
                  : accentColor.withValues(alpha: 0.4),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _CardInfoColumn(
              title: alarm.title,
              subtitle: 'Radius ${alarm.radiusMeters.round()} m$distanceSuffix',
              subtitleColor: AppColors.textSecondary,
            ),
          ),
          TextButton(
            onPressed: () => onTestSelectedAlarm(alarm),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 32),
            ),
            child: const Text(
              'Tes',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            key: ValueKey('btn_edit_selected_alarm_${alarm.id}'),
            tooltip: 'Edit alarm',
            onPressed: () => onEditSelectedAlarm(alarm),
            icon: const Icon(
              Icons.edit_outlined,
              size: 18,
              color: AppColors.textSecondary,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          ),
          const SizedBox(width: 2),
          MinimalSwitch(
            value: alarm.isEnabled,
            onChanged: (_) => onToggleSelectedAlarm(alarm.id),
          ),
          const SizedBox(width: 2),
          _HudCloseButton(onPressed: onClearSelection),
        ],
      ),
    );
  }

  Widget _buildPickedPointCard(LatLng point) {
    final title = isResolvingPlace
        ? 'Mencari nama lokasi...'
        : (pickedPlaceName ??
            '${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)}');

    return GlassSurface(
      key: const ValueKey('map_picked_point_card'),
      borderRadius: 18,
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.add_location_alt_rounded,
              size: 19,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _CardInfoColumn(
              title: title,
              subtitle:
                  '${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}',
              subtitleColor: AppColors.textTertiary,
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: () => onCreateAlarmAtPickedPoint(point),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: const Size(0, 34),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            child: const Text('Pasang Alarm'),
          ),
          const SizedBox(width: 2),
          _HudCloseButton(onPressed: onClearSelection),
        ],
      ),
    );
  }

  Widget _buildIdleHintPill() {
    final dotColor = isTracking
        ? AppColors.liveGreen
        : (hasUserPosition ? AppColors.primary : AppColors.textTertiary);

    return Align(
      alignment: Alignment.centerLeft,
      child: GlassSurface(
        key: const ValueKey('map_status_hint_pill'),
        borderRadius: 16,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                isTracking
                    ? 'GPS aktif • Ketuk peta untuk pasang alarm'
                    : 'Ketuk atau tahan peta untuk pasang alarm',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardInfoColumn extends StatelessWidget {
  const _CardInfoColumn({
    required this.title,
    required this.subtitle,
    required this.subtitleColor,
  });

  final String title;
  final String subtitle;
  final Color subtitleColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: TextStyle(fontSize: 11.5, color: subtitleColor),
        ),
      ],
    );
  }
}

class _HudCloseButton extends StatelessWidget {
  const _HudCloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      icon: const Icon(
        Icons.close_rounded,
        size: 18,
        color: AppColors.textSecondary,
      ),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
    );
  }
}
