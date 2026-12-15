import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:napnap/core/router/app_router.dart';
import 'package:napnap/core/services/geocoding_service.dart';
import 'package:napnap/core/services/location_service.dart';
import 'package:napnap/core/theme/app_theme.dart';
import 'package:napnap/features/alarm/domain/models/location_alarm.dart';
import 'package:napnap/features/alarm/presentation/providers/alarm_list_provider.dart';
import 'package:napnap/features/alarm/presentation/providers/location_monitor_provider.dart';
import 'package:napnap/features/alarm/presentation/widgets/alarm_ringing_overlay.dart';
import 'package:napnap/features/map/presentation/widgets/add_alarm_morph_button.dart';
import 'package:napnap/features/map/presentation/widgets/alarm_sheet_panel.dart';
import 'package:napnap/features/map/presentation/widgets/home_top_overlay.dart';
import 'package:napnap/features/map/presentation/widgets/map_active_controls.dart';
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

  String? _selectedAlarmId;
  LatLng? _pickedPoint;
  String? _pickedPlaceName;
  bool _isResolvingPlace = false;
  bool _isSearchOpen = false;
  bool _followUser = false;
  bool _hasCenteredOnFirstFix = false;
  int _reverseGeocodeToken = 0;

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

  /// Memusatkan target di area peta yang terlihat di atas bottom sheet.
  void _moveCameraVisible(
    LatLng target, {
    double? zoom,
    double? targetExtent,
  }) {
    final targetZoom = zoom ?? _mapController.camera.zoom;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final extent = targetExtent ?? _sheetExtent.value;
    final sheetFraction = extent < 0.75 ? extent.clamp(0.0, 0.55) : 0.0;

    if (screenHeight <= 0 || sheetFraction <= 0.0) {
      _mapController.move(target, targetZoom);
      return;
    }

    final metersPerPixel = 156543.03392 *
        math.cos(target.latitude * math.pi / 180) /
        math.pow(2, targetZoom);
    final latOffset =
        ((screenHeight * sheetFraction * 0.5) * metersPerPixel) / 111320.0;
    _mapController.move(
      LatLng(target.latitude - latOffset, target.longitude),
      targetZoom,
    );
  }

  Future<void> _initLocationTracking({required bool moveCamera}) async {
    final pos = await ref
        .read(locationMonitorProvider.notifier)
        .initializeAndTrack();
    if (!mounted) return;

    if (pos != null) {
      if (moveCamera || !_hasCenteredOnFirstFix) {
        _hasCenteredOnFirstFix = true;
        _moveCameraVisible(pos, zoom: 15.2);
      }
      return;
    }

    if (moveCamera) {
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
    setState(() => _followUser = true);
    if (userPos != null) {
      _moveCameraVisible(userPos, zoom: 15.5);
      return;
    }
    await _initLocationTracking(moveCamera: true);
  }

  void _openMapSheet(double minSheetSize) {
    _animateSheetTo(minSheetSize);
    final userPos = ref.read(locationMonitorProvider).currentPosition;
    if (userPos != null && _selectedAlarmId == null && _pickedPoint == null) {
      _moveCameraVisible(userPos, zoom: 15.2, targetExtent: minSheetSize);
    }
  }

  void _selectAlarm(LocationAlarm alarm, {bool expandMidSheet = false}) {
    final nextExtent =
        expandMidSheet && _sheetExtent.value > 0.65 ? _midSheetSize : null;
    setState(() {
      _selectedAlarmId = alarm.id;
      _pickedPoint = null;
      _pickedPlaceName = null;
      _isResolvingPlace = false;
      _followUser = false;
      _isSearchOpen = false;
    });
    _moveCameraVisible(
      LatLng(alarm.latitude, alarm.longitude),
      zoom: 15.5,
      targetExtent: nextExtent,
    );
    if (nextExtent != null) _animateSheetTo(nextExtent);
  }

  Future<void> _onMapTap(LatLng point) async {
    FocusScope.of(context).unfocus();
    if (_isSearchOpen) {
      setState(() => _isSearchOpen = false);
      return;
    }
    if (_selectedAlarmId != null) {
      setState(() => _selectedAlarmId = null);
      return;
    }

    final token = ++_reverseGeocodeToken;
    setState(() {
      _pickedPoint = point;
      _pickedPlaceName = null;
      _isResolvingPlace = true;
      _followUser = false;
    });

    final name = await ref
        .read(geocodingServiceProvider)
        .reverseGeocode(point.latitude, point.longitude);
    if (!mounted || token != _reverseGeocodeToken) return;

    setState(() {
      _isResolvingPlace = false;
      _pickedPlaceName = name;
    });
  }

  void _selectSearchResult(PlaceSearchResult result) {
    final point = LatLng(result.latitude, result.longitude);
    FocusScope.of(context).unfocus();
    _reverseGeocodeToken++;

    setState(() {
      _isSearchOpen = false;
      _selectedAlarmId = null;
      _pickedPoint = point;
      _pickedPlaceName = result.shortName;
      _isResolvingPlace = false;
      _followUser = false;
    });
    _moveCameraVisible(point, zoom: 15.5);
  }

  void _zoomBy(double delta) {
    final camera = _mapController.camera;
    _mapController.move(camera.center, (camera.zoom + delta).clamp(3.0, 18.5));
  }

  void _fitAllAlarms(List<LocationAlarm> alarms, LatLng? userPos) {
    final points = [
      ...alarms.map((a) => LatLng(a.latitude, a.longitude)),
      ?userPos,
    ];
    if (points.isEmpty) return;

    setState(() => _followUser = false);
    if (points.length == 1) {
      _moveCameraVisible(points.first, zoom: 15.2);
      return;
    }

    final topInset = MediaQuery.paddingOf(context).top;
    final bottomSheetHeight =
        MediaQuery.sizeOf(context).height * _sheetExtent.value.clamp(0.0, 0.55);

    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(points),
        padding: EdgeInsets.fromLTRB(48, topInset + 96, 68, bottomSheetHeight + 68),
        maxZoom: 16.0,
      ),
    );
  }

  void _clearMapSelection() {
    _reverseGeocodeToken++;
    setState(() {
      _selectedAlarmId = null;
      _pickedPoint = null;
      _pickedPlaceName = null;
      _isResolvingPlace = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final alarms = ref.watch(alarmListProvider);
    final monitorState = ref.watch(locationMonitorProvider);
    final monitorNotifier = ref.read(locationMonitorProvider.notifier);

    ref.listen<LocationMonitorState>(locationMonitorProvider, (previous, next) {
      final pos = next.currentPosition;
      if (_followUser &&
          pos != null &&
          pos != previous?.currentPosition &&
          _sheetExtent.value < 0.85) {
        _moveCameraVisible(pos);
      }
    });

    final selectedAlarm = _selectedAlarmId == null
        ? null
        : alarms.where((a) => a.id == _selectedAlarmId).firstOrNull;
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
              isTracking: monitorState.isTracking,
              selectedAlarmId: selectedAlarm?.id,
              pickedPoint: _pickedPoint,
              onMapTap: _onMapTap,
              onLongPress: (point) =>
                  context.push(AppRoutes.addAlarm, extra: point),
              onAlarmTap: (alarm) {
                FocusScope.of(context).unfocus();
                _selectAlarm(alarm);
              },
              onPositionChanged: (_, hasGesture) {
                if (hasGesture && _followUser) {
                  setState(() => _followUser = false);
                }
              },
            ),
          ),
          MapActiveControls(
            sheetExtent: _sheetExtent,
            isTracking: monitorState.isTracking,
            hasUserPosition: monitorState.currentPosition != null,
            isSearchOpen: _isSearchOpen,
            selectedAlarm: selectedAlarm,
            selectedAlarmDistance: selectedAlarm != null
                ? monitorNotifier.distanceToAlarm(selectedAlarm)
                : null,
            pickedPoint: _pickedPoint,
            pickedPlaceName: _pickedPlaceName,
            isResolvingPlace: _isResolvingPlace,
            onToggleSearch: () => setState(() => _isSearchOpen = !_isSearchOpen),
            onSelectSearchResult: _selectSearchResult,
            onZoomIn: () => _zoomBy(1.0),
            onZoomOut: () => _zoomBy(-1.0),
            onFitAllAlarms: () =>
                _fitAllAlarms(alarms, monitorState.currentPosition),
            onToggleSelectedAlarm: (id) =>
                ref.read(alarmListProvider.notifier).toggleAlarm(id),
            onTestSelectedAlarm: monitorNotifier.triggerTestAlarm,
            onClearSelection: _clearMapSelection,
            onCreateAlarmAtPickedPoint: (point) {
              _clearMapSelection();
              context.push(AppRoutes.addAlarm, extra: point);
            },
          ),
          AlarmSheetPanel(
            sheetController: _sheetController,
            sheetExtent: _sheetExtent,
            scrollOffset: _scrollOffset,
            alarms: alarms,
            activeCount: alarms.where((a) => a.isEnabled).length,
            minSheetSize: minSheetSize,
            midSheetSize: _midSheetSize,
            maxSheetSize: _maxSheetSize,
            distanceForAlarm: monitorNotifier.distanceToAlarm,
            onExpandSheet: () => _animateSheetTo(_maxSheetSize),
            onFocusAlarm: (alarm) => _selectAlarm(alarm, expandMidSheet: true),
            onToggleAlarm: (id) =>
                ref.read(alarmListProvider.notifier).toggleAlarm(id),
            onTestAlarm: monitorNotifier.triggerTestAlarm,
            onDeleteAlarm: (id) {
              if (_selectedAlarmId == id) {
                setState(() => _selectedAlarmId = null);
              }
              ref.read(alarmListProvider.notifier).removeAlarm(id);
            },
          ),
          HomeTopOverlay(
            sheetExtent: _sheetExtent,
            scrollOffset: _scrollOffset,
            isTracking: monitorState.isTracking,
            hasUserPosition: monitorState.currentPosition != null,
            isFollowingUser: _followUser,
            onOpenMap: () => _openMapSheet(minSheetSize),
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
