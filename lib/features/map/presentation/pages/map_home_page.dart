import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:napnap/core/router/app_router.dart';
import 'package:napnap/core/services/location_service.dart';
import 'package:napnap/core/theme/app_theme.dart';
import 'package:napnap/features/alarm/domain/models/location_alarm.dart';
import 'package:napnap/features/alarm/presentation/providers/alarm_list_provider.dart';
import 'package:napnap/features/alarm/presentation/providers/location_monitor_provider.dart';
import 'package:napnap/features/alarm/presentation/widgets/alarm_ringing_overlay.dart';
import 'package:napnap/features/map/presentation/widgets/add_alarm_morph_button.dart';
import 'package:napnap/features/map/presentation/widgets/alarm_sheet_panel.dart';
import 'package:napnap/features/map/presentation/widgets/home_top_overlay.dart';
import 'package:napnap/features/map/presentation/widgets/map_canvas_layer.dart';

class MapHomePage extends ConsumerStatefulWidget {
  const MapHomePage({super.key});

  @override
  ConsumerState<MapHomePage> createState() => _MapHomePageState();
}

class _MapHomePageState extends ConsumerState<MapHomePage> {
  static const double _midSheetSize = 0.46;
  static const double _maxSheetSize = 1.0;

  final MapController _mapController = MapController();
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  final ValueNotifier<double> _sheetExtent = ValueNotifier<double>(_maxSheetSize);
  final ValueNotifier<double> _scrollOffset = ValueNotifier<double>(0.0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initLocationTracking(moveCamera: false);
    });
  }

  @override
  void dispose() {
    _sheetController.dispose();
    _sheetExtent.dispose();
    _scrollOffset.dispose();
    _mapController.dispose();
    super.dispose();
  }

  double _computeMinSheetSize(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    if (screenHeight <= 0) return 0.22;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return ((156.0 + bottomInset) / screenHeight).clamp(0.20, 0.30);
  }

  void _animateSheetTo(double targetSize) {
    if (!_sheetController.isAttached) return;
    _sheetController.animateTo(
      targetSize,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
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
    if (_sheetExtent.value > 0.65) {
      _animateSheetTo(_midSheetSize);
    }
  }

  @override
  Widget build(BuildContext context) {
    final alarms = ref.watch(alarmListProvider);
    final monitorState = ref.watch(locationMonitorProvider);
    final monitorNotifier = ref.read(locationMonitorProvider.notifier);

    final activeCount = alarms.where((a) => a.isEnabled).length;
    final minSheetSize = _computeMinSheetSize(context);

    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: Stack(
        children: [
          Positioned.fill(
            child: MapCanvasLayer(
              mapController: _mapController,
              alarms: alarms,
              userPos: monitorState.currentPosition,
              onLongPress: (point) =>
                  context.push(AppRoutes.addAlarm, extra: point),
            ),
          ),
          AlarmSheetPanel(
            sheetController: _sheetController,
            sheetExtent: _sheetExtent,
            scrollOffset: _scrollOffset,
            alarms: alarms,
            activeCount: activeCount,
            minSheetSize: minSheetSize,
            midSheetSize: _midSheetSize,
            maxSheetSize: _maxSheetSize,
            distanceForAlarm: monitorNotifier.distanceToAlarm,
            onExpandSheet: () => _animateSheetTo(_maxSheetSize),
            onFocusAlarm: _focusAlarm,
            onToggleAlarm: (id) =>
                ref.read(alarmListProvider.notifier).toggleAlarm(id),
            onTestAlarm: monitorNotifier.triggerTestAlarm,
            onDeleteAlarm: (id) =>
                ref.read(alarmListProvider.notifier).removeAlarm(id),
          ),
          HomeTopOverlay(
            sheetExtent: _sheetExtent,
            scrollOffset: _scrollOffset,
            isTracking: monitorState.isTracking,
            hasUserPosition: monitorState.currentPosition != null,
            onOpenMap: () => _animateSheetTo(minSheetSize),
            onRecenterUser: _recenterToUser,
            onOpenSettings: () => context.push(AppRoutes.settings),
          ),
          AddAlarmMorphButton(
            sheetExtent: _sheetExtent,
            onPressed: () => context.push(AppRoutes.addAlarm),
          ),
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
