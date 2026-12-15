import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:napnap/core/constants/app_constants.dart';
import 'package:napnap/features/alarm/domain/models/location_alarm.dart';

/// Layer peta penuh berisi tile OSM/CartoDB, lingkaran radius geofence, marker alarm, dan posisi GPS.
class MapCanvasLayer extends StatelessWidget {
  const MapCanvasLayer({
    super.key,
    required this.mapController,
    required this.alarms,
    required this.userPos,
    this.onLongPress,
  });

  final MapController mapController;
  final List<LocationAlarm> alarms;
  final LatLng? userPos;
  final ValueChanged<LatLng>? onLongPress;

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
        onLongPress: onLongPress != null ? (_, point) => onLongPress!(point) : null,
      ),
      children: [
        TileLayer(
          urlTemplate: AppConstants.osmTileUrl,
          userAgentPackageName: AppConstants.osmUserAgentPackageName,
        ),
        CircleLayer(
          circles: alarms.map((alarm) {
            final color = Color(alarm.colorValue);
            return CircleMarker(
              point: LatLng(alarm.latitude, alarm.longitude),
              radius: alarm.radiusMeters,
              useRadiusInMeter: true,
              color: color.withValues(
                alpha: alarm.isEnabled ? 0.16 : 0.08,
              ),
              borderColor: color.withValues(
                alpha: alarm.isEnabled ? 0.55 : 0.25,
              ),
              borderStrokeWidth: 1.5,
            );
          }).toList(),
        ),
        MarkerLayer(
          markers: [
            ...alarms.map((alarm) {
              final color = Color(alarm.colorValue);
              return Marker(
                point: LatLng(alarm.latitude, alarm.longitude),
                width: 24,
                height: 24,
                child: Container(
                  decoration: BoxDecoration(
                    color: alarm.isEnabled
                        ? color
                        : color.withValues(alpha: 0.45),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: 3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              );
            }),
            if (userPos != null)
              Marker(
                point: userPos!,
                width: 34,
                height: 34,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF0EA5E9).withValues(alpha: 0.24),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0284C7),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white,
                        width: 2.5,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
