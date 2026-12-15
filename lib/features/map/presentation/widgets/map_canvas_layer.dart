import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:napnap/core/constants/app_constants.dart';
import 'package:napnap/core/theme/app_theme.dart';
import 'package:napnap/features/alarm/domain/models/location_alarm.dart';

/// Layer peta interaktif: tile OSM/CartoDB, geofence radius, marker alarm, pin pratinjau, dan GPS live.
class MapCanvasLayer extends StatelessWidget {
  const MapCanvasLayer({
    super.key,
    required this.mapController,
    required this.alarms,
    required this.userPos,
    required this.isTracking,
    this.selectedAlarmId,
    this.pickedPoint,
    this.previewRadiusMeters = AppConstants.defaultAlarmRadiusMeters,
    this.isAddingAlarm = false,
    this.isDraggingMap = false,
    this.onMapTap,
    this.onLongPress,
    this.onAlarmTap,
    this.onPositionChanged,
  });

  final MapController mapController;
  final List<LocationAlarm> alarms;
  final LatLng? userPos;
  final bool isTracking;
  final String? selectedAlarmId;
  final LatLng? pickedPoint;
  final double previewRadiusMeters;
  final bool isAddingAlarm;
  final bool isDraggingMap;
  final ValueChanged<LatLng>? onMapTap;
  final ValueChanged<LatLng>? onLongPress;
  final ValueChanged<LocationAlarm>? onAlarmTap;
  final void Function(MapCamera camera, bool hasGesture)? onPositionChanged;

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: mapController,
      options: MapOptions(
        initialCenter: const LatLng(
          AppConstants.defaultLatitude,
          AppConstants.defaultLongitude,
        ),
        initialZoom: AppConstants.defaultZoom,
        minZoom: 3.0,
        maxZoom: 18.5,
        onTap: onMapTap != null ? (_, point) => onMapTap!(point) : null,
        onLongPress:
            onLongPress != null ? (_, point) => onLongPress!(point) : null,
        onPositionChanged: onPositionChanged,
      ),
      children: [
        TileLayer(
          urlTemplate: AppConstants.osmTileUrl,
          userAgentPackageName: AppConstants.osmUserAgentPackageName,
        ),
        CircleLayer(
          circles: [
            for (final alarm in alarms) _buildAlarmCircle(alarm),
            if (pickedPoint != null)
              CircleMarker(
                point: pickedPoint!,
                radius: previewRadiusMeters,
                useRadiusInMeter: true,
                color: AppColors.primary.withValues(alpha: 0.14),
                borderColor: AppColors.primary.withValues(alpha: 0.72),
                borderStrokeWidth: 1.6,
              ),
          ],
        ),
        MarkerLayer(
          markers: [
            for (final alarm in alarms) _buildAlarmMarker(alarm),
            if (pickedPoint != null)
              Marker(
                key: ValueKey(
                  isAddingAlarm ? 'map_add_target_pin' : 'map_picked_pin_marker',
                ),
                point: pickedPoint!,
                width: 48,
                height: isAddingAlarm ? 48 : 42,
                alignment: Alignment.topCenter,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      transform: Matrix4.translationValues(
                        0,
                        isAddingAlarm && isDraggingMap ? -8 : 0,
                        0,
                      ),
                      child: const Icon(
                        Icons.location_on_rounded,
                        size: 42,
                        color: AppColors.primary,
                        shadows: [
                          Shadow(
                            color: Colors.black26,
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                    ),
                    if (isAddingAlarm)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        width: isDraggingMap ? 8 : 12,
                        height: isDraggingMap ? 4 : 5,
                        decoration: BoxDecoration(
                          color: AppColors.ink.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                  ],
                ),
              ),
            if (userPos != null)
              Marker(
                key: const ValueKey('map_user_gps_marker'),
                point: userPos!,
                width: 40,
                height: 40,
                child: _LiveGpsMarker(isTracking: isTracking),
              ),
          ],
        ),
      ],
    );
  }

  CircleMarker _buildAlarmCircle(LocationAlarm alarm) {
    final color = Color(alarm.colorValue);
    final isSelected = alarm.id == selectedAlarmId;
    return CircleMarker(
      point: LatLng(alarm.latitude, alarm.longitude),
      radius: alarm.radiusMeters,
      useRadiusInMeter: true,
      color: color.withValues(
        alpha: isSelected ? 0.24 : (alarm.isEnabled ? 0.15 : 0.07),
      ),
      borderColor: color.withValues(
        alpha: isSelected ? 0.9 : (alarm.isEnabled ? 0.55 : 0.25),
      ),
      borderStrokeWidth: isSelected ? 2.4 : 1.5,
    );
  }

  Marker _buildAlarmMarker(LocationAlarm alarm) {
    final color = Color(alarm.colorValue);
    final isSelected = alarm.id == selectedAlarmId;
    final dotSize = isSelected ? 28.0 : 22.0;

    return Marker(
      point: LatLng(alarm.latitude, alarm.longitude),
      width: isSelected ? 40 : 34,
      height: isSelected ? 40 : 34,
      child: GestureDetector(
        key: ValueKey('map_alarm_marker_${alarm.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: onAlarmTap != null ? () => onAlarmTap!(alarm) : null,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            width: dotSize,
            height: dotSize,
            decoration: BoxDecoration(
              color: alarm.isEnabled ? color : color.withValues(alpha: 0.45),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white,
                width: isSelected ? 3.5 : 2.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: (isSelected ? color : Colors.black)
                      .withValues(alpha: isSelected ? 0.4 : 0.22),
                  blurRadius: isSelected ? 10 : 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LiveGpsMarker extends StatefulWidget {
  const _LiveGpsMarker({required this.isTracking});

  final bool isTracking;

  @override
  State<_LiveGpsMarker> createState() => _LiveGpsMarkerState();
}

class _LiveGpsMarkerState extends State<_LiveGpsMarker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    if (widget.isTracking) _pulseController.repeat();
  }

  @override
  void didUpdateWidget(covariant _LiveGpsMarker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isTracking && !_pulseController.isAnimating) {
      _pulseController.repeat();
    } else if (!widget.isTracking && _pulseController.isAnimating) {
      _pulseController.stop();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        AnimatedBuilder(
          animation: _pulseController,
          builder: (context, _) {
            final progress = widget.isTracking ? _pulseController.value : 0.35;
            return Container(
              width: 18.0 + (22.0 * progress),
              height: 18.0 + (22.0 * progress),
              decoration: BoxDecoration(
                color: const Color(0xFF0EA5E9).withValues(
                  alpha: widget.isTracking ? (1.0 - progress) * 0.35 : 0.2,
                ),
                shape: BoxShape.circle,
              ),
            );
          },
        ),
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: const Color(0xFF0284C7),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 4,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
