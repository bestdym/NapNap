import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:napnap/core/constants/app_constants.dart';
import 'package:napnap/core/router/app_router.dart';
import 'package:napnap/core/services/location_service.dart';
import 'package:napnap/core/theme/app_theme.dart';
import 'package:napnap/features/alarm/domain/models/location_alarm.dart';
import 'package:napnap/features/alarm/presentation/providers/alarm_list_provider.dart';
import 'package:napnap/features/alarm/presentation/providers/location_monitor_provider.dart';
import 'package:napnap/features/alarm/presentation/widgets/alarm_ringing_overlay.dart';

class MapHomePage extends ConsumerStatefulWidget {
  const MapHomePage({super.key});

  @override
  ConsumerState<MapHomePage> createState() => _MapHomePageState();
}

class _MapHomePageState extends ConsumerState<MapHomePage> {
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initLocationTracking(moveCamera: false);
    });
  }

  Future<void> _initLocationTracking({required bool moveCamera}) async {
    final pos = await ref
        .read(locationMonitorProvider.notifier)
        .initializeAndTrack();

    if (!mounted) return;
    if (pos != null && moveCamera) {
      _mapController.move(pos, 15.5);
    } else if (pos == null && moveCamera) {
      final status = ref.read(locationMonitorProvider).accessStatus;
      final message = switch (status) {
        LocationAccessStatus.serviceDisabled =>
          'GPS mati. Aktifkan layanan lokasi di perangkat Anda.',
        LocationAccessStatus.deniedForever =>
          'Izin lokasi ditolak permanen. Aktifkan di Pengaturan aplikasi.',
        _ => 'Izin lokasi diperlukan untuk memantau posisi Anda.',
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<void> _recenterToUser() async {
    final userPos = ref.read(locationMonitorProvider).currentPosition;
    if (userPos != null) {
      _mapController.move(userPos, 15.5);
      return;
    }
    await _initLocationTracking(moveCamera: true);
  }

  void _focusAlarm(LocationAlarm alarm) {
    _mapController.move(
      LatLng(alarm.latitude, alarm.longitude),
      15.5,
    );
  }

  @override
  Widget build(BuildContext context) {
    final alarms = ref.watch(alarmListProvider);
    final monitorState = ref.watch(locationMonitorProvider);
    final monitorNotifier = ref.read(locationMonitorProvider.notifier);

    final activeCount = alarms.where((a) => a.isEnabled).length;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final mapHeight = screenHeight * 0.44;
    final userPos = monitorState.currentPosition;

    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: Stack(
        children: [
          Column(
            children: [
              // Bagian Atas: Peta Interaktif + Floating Header
              SizedBox(
                height: mapHeight,
                width: double.infinity,
                child: Stack(
                  children: [
                    FlutterMap(
                      mapController: _mapController,
                      options: const MapOptions(
                        initialCenter: LatLng(
                          AppConstants.defaultLatitude,
                          AppConstants.defaultLongitude,
                        ),
                        initialZoom: AppConstants.defaultZoom,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: AppConstants.osmTileUrl,
                          userAgentPackageName:
                              AppConstants.osmUserAgentPackageName,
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
                            // Marker titik alarm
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
                                        color:
                                            Colors.black.withValues(alpha: 0.2),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),

                            // Marker posisi pengguna live (GPS)
                            if (userPos != null)
                              Marker(
                                point: userPos,
                                width: 34,
                                height: 34,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0EA5E9)
                                        .withValues(alpha: 0.24),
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
                    ),

                    // Overlay Atas: Brand Pill (Kiri) & Tombol Lokasi/Pengaturan (Kanan)
                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Pill "Nap Nap"
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.08),
                                    blurRadius: 12,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: monitorState.isTracking
                                          ? const Color(0xFF16A34A)
                                          : AppColors.primary,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const SizedBox(width: 9, height: 9),
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    AppConstants.appName,
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Tombol Recenter GPS & Pengaturan
                            Row(
                              children: [
                                _MapCircleButton(
                                  icon: Icons.my_location_rounded,
                                  tooltip: 'Lokasi saya',
                                  iconColor: userPos != null
                                      ? AppColors.primary
                                      : AppColors.textPrimary,
                                  onTap: _recenterToUser,
                                ),
                                const SizedBox(width: 10),
                                _MapCircleButton(
                                  icon: Icons.settings_outlined,
                                  tooltip: 'Pengaturan',
                                  onTap: () => context.push(AppRoutes.settings),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Bagian Bawah: Daftar Alarm
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.pageBackground,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 16,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Header Daftar Alarm + Badge Aktif
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Daftar Alarm',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                '$activeCount Aktif',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // List Alarm
                      Expanded(
                        child: alarms.isEmpty
                            ? const Center(
                                child: Text(
                                  'Belum ada alarm lokasi.\nTekan tombol + untuk menambah.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 14,
                                  ),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  0,
                                  20,
                                  100,
                                ),
                                itemCount: alarms.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final alarm = alarms[index];
                                  final distance =
                                      monitorNotifier.distanceToAlarm(alarm);

                                  return _AlarmCard(
                                    alarm: alarm,
                                    distanceMeters: distance,
                                    onTap: () => _focusAlarm(alarm),
                                    onToggle: () => ref
                                        .read(alarmListProvider.notifier)
                                        .toggleAlarm(alarm.id),
                                    onTestAlarm: () =>
                                        monitorNotifier.triggerTestAlarm(alarm),
                                    onDelete: () => ref
                                        .read(alarmListProvider.notifier)
                                        .removeAlarm(alarm.id),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Tombol + (Tambah Alarm) di Tengah Bawah
          Positioned(
            left: 0,
            right: 0,
            bottom: 24,
            child: SafeArea(
              top: false,
              child: Center(
                child: SizedBox(
                  width: 58,
                  height: 58,
                  child: FloatingActionButton(
                    heroTag: 'add_alarm_fab',
                    elevation: 4,
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: const CircleBorder(),
                    onPressed: () => context.push(AppRoutes.addAlarm),
                    child: const Icon(Icons.add_rounded, size: 30),
                  ),
                ),
              ),
            ),
          ),

          // Overlay Alarm Berbunyi
          if (monitorState.ringingAlarm != null)
            Positioned.fill(
              child: AlarmRingingOverlay(
                alarm: monitorState.ringingAlarm!,
                distanceMeters: monitorState.ringingDistanceMeters,
                isTest: monitorState.isTestRing,
                onDismiss: monitorNotifier.dismissActiveAlarm,
              ),
            ),
        ],
      ),
    );
  }
}

class _MapCircleButton extends StatelessWidget {
  const _MapCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.iconColor = AppColors.textPrimary,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 3,
        shadowColor: Colors.black.withValues(alpha: 0.12),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              icon,
              size: 20,
              color: iconColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _AlarmCard extends StatelessWidget {
  const _AlarmCard({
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
