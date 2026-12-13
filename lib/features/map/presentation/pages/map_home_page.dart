import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:napnap/core/constants/app_constants.dart';
import 'package:napnap/core/router/app_router.dart';
import 'package:napnap/core/services/location_service.dart';
import 'package:napnap/core/theme/app_theme.dart';
import 'package:napnap/core/widgets/minimal_widgets.dart';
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
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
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
    final mapHeight = screenHeight * 0.45;
    final userPos = monitorState.currentPosition;

    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: Stack(
        children: [
          Column(
            children: [
              // Bagian Atas: Peta Interaktif + Frosted Glass Controls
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
                                alpha: alarm.isEnabled ? 0.14 : 0.05,
                              ),
                              borderColor: color.withValues(
                                alpha: alarm.isEnabled ? 0.55 : 0.2,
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
                                width: 22,
                                height: 22,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: alarm.isEnabled
                                        ? color
                                        : color.withValues(alpha: 0.4),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 3,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color:
                                            color.withValues(alpha: 0.3),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                            if (userPos != null)
                              Marker(
                                point: userPos,
                                width: 34,
                                height: 34,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0EA5E9)
                                        .withValues(alpha: 0.22),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Container(
                                    width: 14,
                                    height: 14,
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

                    // Subtle bottom gradient scrim for seamless sheet transition
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 36,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                AppColors.pageBackground.withValues(alpha: 0),
                                AppColors.pageBackground
                                    .withValues(alpha: 0.65),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Top Floating Glass Bar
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
                            GlassSurface(
                              borderRadius: 24,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: monitorState.isTracking
                                          ? AppColors.liveGreen
                                          : AppColors.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    AppConstants.appName,
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                _GlassIconButton(
                                  icon: Icons.my_location_rounded,
                                  tooltip: 'Lokasi saya',
                                  iconColor: userPos != null
                                      ? AppColors.primary
                                      : AppColors.textPrimary,
                                  onTap: _recenterToUser,
                                ),
                                const SizedBox(width: 8),
                                _GlassIconButton(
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

              // Bagian Bawah: Daftar Alarm Minimalis
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.pageBackground,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.ink.withValues(alpha: 0.05),
                        blurRadius: 20,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 34,
                        height: 3.5,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD5DCE6),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Header Section
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Daftar Alarm',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.4,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: activeCount > 0
                                    ? AppColors.primarySoft
                                    : AppColors.subtleFill,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$activeCount Aktif',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: activeCount > 0
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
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
                            ? Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 52,
                                      height: 52,
                                      decoration: const BoxDecoration(
                                        color: AppColors.subtleFill,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.location_off_outlined,
                                        color: AppColors.textTertiary,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'Belum ada alarm lokasi',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Tambahkan lokasi tujuan agar kami bangunkan Anda.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  2,
                                  20,
                                  104,
                                ),
                                itemCount: alarms.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 10),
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

          // Modern Pill CTA Button di Tengah Bawah
          Positioned(
            left: 0,
            right: 0,
            bottom: 22,
            child: SafeArea(
              top: false,
              child: Center(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.28),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: FilledButton.icon(
                    onPressed: () => context.push(AppRoutes.addAlarm),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 14,
                      ),
                      shape: const StadiumBorder(),
                      elevation: 0,
                      textStyle: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text('Alarm Baru'),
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

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({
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
      child: GlassSurface(
        borderRadius: 20,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 19, color: iconColor),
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

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.025),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
            child: Row(
              children: [
                // Minimalist colored dot badge
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(
                      alpha: alarm.isEnabled ? 0.1 : 0.05,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: alarm.isEnabled
                          ? accentColor
                          : accentColor.withValues(alpha: 0.4),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Destination & radius metadata
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        alarm.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                          color: alarm.isEnabled
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.subtleFill,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${alarm.radiusMeters.round()} m',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          if (distanceMeters != null) ...[
                            const SizedBox(width: 6),
                            Text(
                              '• ${LocationService.formatDistance(distanceMeters!)} lagi',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textTertiary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // Sleek Minimal Switch
                MinimalSwitch(
                  value: alarm.isEnabled,
                  onChanged: (_) => onToggle(),
                ),
                const SizedBox(width: 2),

                // Subtle action menu
                PopupMenuButton<String>(
                  icon: const Icon(
                    Icons.more_horiz_rounded,
                    size: 19,
                    color: AppColors.textTertiary,
                  ),
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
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
                          SizedBox(width: 10),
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
                            color: Color(0xFFE11D48),
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Hapus',
                            style: TextStyle(color: Color(0xFFE11D48)),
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
      ),
    );
  }
}
