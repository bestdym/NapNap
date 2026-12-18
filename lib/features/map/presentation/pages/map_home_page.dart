import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:napnap/core/constants/app_constants.dart';
import 'package:napnap/core/router/app_router.dart';
import 'package:napnap/core/services/alarm_audio_service.dart';
import 'package:napnap/core/services/geocoding_service.dart';
import 'package:napnap/core/services/location_service.dart';
import 'package:napnap/core/theme/app_theme.dart';
import 'package:napnap/features/alarm/domain/models/location_alarm.dart';
import 'package:napnap/features/alarm/presentation/providers/alarm_list_provider.dart';
import 'package:napnap/features/alarm/presentation/providers/location_monitor_provider.dart';
import 'package:napnap/features/alarm/presentation/widgets/add_alarm_sheet_content.dart';
import 'package:napnap/features/map/presentation/widgets/add_alarm_morph_button.dart';
import 'package:napnap/features/map/presentation/widgets/alarm_sheet_panel.dart';
import 'package:napnap/features/map/presentation/widgets/home_top_overlay.dart';
import 'package:napnap/features/map/presentation/widgets/map_active_controls.dart';
import 'package:napnap/features/map/presentation/widgets/map_canvas_layer.dart';
import 'package:napnap/features/settings/presentation/providers/settings_provider.dart';

class MapHomePage extends ConsumerStatefulWidget {
  const MapHomePage({super.key});

  @override
  ConsumerState<MapHomePage> createState() => _MapHomePageState();
}

class _MapHomePageState extends ConsumerState<MapHomePage> {
  static const double _midSheetSize = 0.46;
  static const double _addAlarmSheetSize = 0.54;
  static const double _maxSheetSize = 1.0;

  final MapController _mapController = MapController();
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  final ValueNotifier<double> _sheetExtent = ValueNotifier<double>(_maxSheetSize);
  final ValueNotifier<double> _scrollOffset = ValueNotifier<double>(0.0);
  final TextEditingController _noteController = TextEditingController();

  String? _selectedAlarmId;
  LatLng? _pickedPoint;
  String? _pickedPlaceName;
  bool _isResolvingPlace = false;
  bool _isSearchOpen = false;
  bool _followUser = true;
  bool _hasCenteredOnFirstFix = false;

  bool _isAddingAlarm = false;
  bool _isDraggingMap = false;
  bool _isPreviewingRingtone = false;
  String? _editingAlarmId;
  double _returnSheetExtent = _maxSheetSize;
  LatLng _draftPoint = const LatLng(
    AppConstants.defaultLatitude,
    AppConstants.defaultLongitude,
  );
  String _draftPlaceName = 'Menentukan lokasi...';
  double _draftRadiusMeters = AppConstants.defaultAlarmRadiusMeters;
  String _draftRingtone = AppConstants.ringtoneOptions.first;
  String _draftDuration = AppConstants.durationOptions[1];

  Timer? _reverseGeocodeDebounce;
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
    _reverseGeocodeDebounce?.cancel();
    _noteController.dispose();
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

  double _visibleMapCenterY(double screenHeight, double topInset, double extent) {
    final sheetFraction = extent < 0.78 ? extent.clamp(0.0, 0.72) : 0.0;
    final visibleTop = topInset + 44.0;
    final visibleBottom = screenHeight * (1.0 - sheetFraction);
    return (visibleTop + visibleBottom) / 2.0;
  }

  /// Memusatkan target di area peta yang terlihat di atas bottom sheet.
  void _moveCameraVisible(
    LatLng target, {
    double? zoom,
    double? targetExtent,
  }) {
    final targetZoom = zoom ?? _mapController.camera.zoom;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final topInset = MediaQuery.paddingOf(context).top;
    final extent = targetExtent ?? _sheetExtent.value;
    if (screenHeight <= 0 || extent >= 0.78) {
      _mapController.move(target, targetZoom);
      return;
    }

    final deltaY =
        (screenHeight * 0.5) - _visibleMapCenterY(screenHeight, topInset, extent);
    final metersPerPixel = 156543.03392 *
        math.cos(target.latitude * math.pi / 180) /
        math.pow(2, targetZoom);
    final latOffset = (deltaY * metersPerPixel) / 111320.0;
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
      if (moveCamera || (!_hasCenteredOnFirstFix && !_isAddingAlarm)) {
        _hasCenteredOnFirstFix = true;
        _moveCameraVisible(pos, zoom: 15.2);
      }
      return;
    }

    if (moveCamera) {
      final status = ref.read(locationMonitorProvider).accessStatus;
      final locationService = ref.read(locationServiceProvider);
      final (message, action) = switch (status) {
        LocationAccessStatus.serviceDisabled => (
            'GPS mati. Aktifkan layanan lokasi di perangkat Anda.',
            SnackBarAction(
              label: 'Aktifkan',
              onPressed: locationService.openLocationSettings,
            ),
          ),
        LocationAccessStatus.deniedForever => (
            'Izin lokasi ditolak permanen. Aktifkan di Pengaturan aplikasi.',
            SnackBarAction(
              label: 'Pengaturan',
              onPressed: locationService.openAppSettings,
            ),
          ),
        LocationAccessStatus.granted => (
            'Sedang mencari sinyal GPS. Pastikan Anda dekat jendela atau di luar ruangan.',
            null,
          ),
        _ => (
            'Izin lokasi diperlukan untuk memantau posisi Anda.',
            null,
          ),
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), action: action),
      );
    }
  }

  Future<void> _recenterToUser() async {
    final notifier = ref.read(locationMonitorProvider.notifier);

    if (_isAddingAlarm) {
      final freshPos = await notifier.refreshCurrentPosition();
      if (!mounted) return;
      if (freshPos != null) {
        setState(() => _draftPoint = freshPos);
        _moveCameraVisible(freshPos, zoom: 15.5);
        _scheduleReverseGeocode(freshPos, immediate: true);
        return;
      }
      await _initLocationTracking(moveCamera: true);
      return;
    }

    setState(() => _followUser = true);
    final freshPos = await notifier.refreshCurrentPosition();
    if (!mounted) return;
    if (freshPos != null) {
      _moveCameraVisible(freshPos, zoom: 15.5);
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

  void _enterAddAlarmMode({
    LatLng? initialPoint,
    String? initialPlaceName,
    LocationAlarm? editingAlarm,
  }) {
    final settings = ref.read(settingsProvider);
    final userPos = ref.read(locationMonitorProvider).currentPosition;
    final targetPoint = editingAlarm != null
        ? LatLng(editingAlarm.latitude, editingAlarm.longitude)
        : (initialPoint ??
            _pickedPoint ??
            userPos ??
            const LatLng(
              AppConstants.defaultLatitude,
              AppConstants.defaultLongitude,
            ));

    _reverseGeocodeDebounce?.cancel();
    _reverseGeocodeToken++;
    ref.read(alarmAudioServiceProvider).stopPreview();
    _noteController.text = editingAlarm?.note ?? '';
    _returnSheetExtent = _sheetExtent.value;

    setState(() {
      _isAddingAlarm = true;
      _editingAlarmId = editingAlarm?.id;
      _isDraggingMap = false;
      _isPreviewingRingtone = false;
      _isSearchOpen = false;
      _followUser = false;
      _selectedAlarmId = null;
      _pickedPoint = null;
      _pickedPlaceName = null;
      _draftPoint = targetPoint;
      _draftRadiusMeters =
          editingAlarm?.radiusMeters ?? AppConstants.defaultAlarmRadiusMeters;
      _draftRingtone = editingAlarm?.ringtone ?? settings.defaultRingtone;
      _draftDuration = editingAlarm?.duration ?? settings.defaultDuration;
      _draftPlaceName =
          editingAlarm?.title ?? initialPlaceName ?? 'Menentukan lokasi...';
      _isResolvingPlace = editingAlarm == null && initialPlaceName == null;
    });

    _moveCameraVisible(
      targetPoint,
      zoom: math.max(_mapController.camera.zoom, 15.5),
      targetExtent: _addAlarmSheetSize,
    );
    _animateSheetTo(_addAlarmSheetSize);

    if (editingAlarm == null && initialPlaceName == null) {
      _scheduleReverseGeocode(targetPoint, immediate: true);
    }
  }

  void _exitAddAlarmMode({double? targetExtent}) {
    FocusScope.of(context).unfocus();
    _reverseGeocodeDebounce?.cancel();
    _reverseGeocodeToken++;
    ref.read(alarmAudioServiceProvider).stopPreview();

    setState(() {
      _isAddingAlarm = false;
      _editingAlarmId = null;
      _isDraggingMap = false;
      _isPreviewingRingtone = false;
      _isSearchOpen = false;
      _isResolvingPlace = false;
    });
    _animateSheetTo(targetExtent ?? _returnSheetExtent);
  }

  void _saveDraftAlarm() {
    final title = _draftPlaceName.startsWith('Menentukan')
        ? 'Lokasi Ditandai'
        : _draftPlaceName;
    final notifier = ref.read(alarmListProvider.notifier);

    if (_editingAlarmId != null) {
      notifier.updateAlarm(
        id: _editingAlarmId!,
        title: title,
        latitude: _draftPoint.latitude,
        longitude: _draftPoint.longitude,
        radiusMeters: _draftRadiusMeters,
        ringtone: _draftRingtone,
        duration: _draftDuration,
        note: _noteController.text,
      );
    } else {
      notifier.addAlarm(
        title: title,
        latitude: _draftPoint.latitude,
        longitude: _draftPoint.longitude,
        radiusMeters: _draftRadiusMeters,
        ringtone: _draftRingtone,
        duration: _draftDuration,
        note: _noteController.text,
      );
    }

    ref.read(locationMonitorProvider.notifier).ensureBackgroundPermissionIfNeeded();
    _exitAddAlarmMode(
      targetExtent: _returnSheetExtent > 0.75 ? _maxSheetSize : _midSheetSize,
    );
  }

  Future<void> _toggleRingtonePreview() async {
    final audio = ref.read(alarmAudioServiceProvider);
    if (_isPreviewingRingtone) {
      await audio.stopPreview();
      if (mounted) setState(() => _isPreviewingRingtone = false);
      return;
    }

    setState(() => _isPreviewingRingtone = true);
    await audio.previewRingtone(
      _draftRingtone,
      onFinished: () {
        if (mounted) setState(() => _isPreviewingRingtone = false);
      },
    );
  }

  void _scheduleReverseGeocode(LatLng point, {bool immediate = false}) {
    _reverseGeocodeDebounce?.cancel();
    final token = ++_reverseGeocodeToken;
    _reverseGeocodeDebounce = Timer(
      Duration(milliseconds: immediate ? 80 : 550),
      () async {
        if (!mounted || token != _reverseGeocodeToken) return;
        setState(() {
          _isDraggingMap = false;
          _isResolvingPlace = true;
        });

        final name = await ref
            .read(geocodingServiceProvider)
            .reverseGeocode(point.latitude, point.longitude);
        if (!mounted || token != _reverseGeocodeToken) return;

        setState(() {
          _isResolvingPlace = false;
          if (_isAddingAlarm) {
            _draftPlaceName = name ??
                'Titik (${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)})';
          } else {
            _pickedPlaceName = name;
          }
        });
      },
    );
  }

  Future<void> _onMapTap(LatLng point) async {
    FocusScope.of(context).unfocus();
    if (_isSearchOpen) {
      setState(() => _isSearchOpen = false);
      return;
    }

    if (_isAddingAlarm) {
      setState(() {
        _draftPoint = point;
        _isDraggingMap = false;
      });
      _moveCameraVisible(point);
      _scheduleReverseGeocode(point, immediate: true);
      return;
    }

    if (_selectedAlarmId != null) {
      setState(() => _selectedAlarmId = null);
      return;
    }

    setState(() {
      _pickedPoint = point;
      _pickedPlaceName = null;
      _isResolvingPlace = true;
      _followUser = false;
    });
    _scheduleReverseGeocode(point, immediate: true);
  }

  void _onMapPositionChanged(MapCamera camera, bool hasGesture) {
    if (!hasGesture) return;

    if (_followUser) {
      setState(() => _followUser = false);
    }

    if (_isAddingAlarm) {
      final topInset = MediaQuery.paddingOf(context).top;
      final size = camera.nonRotatedSize;
      final centerY =
          _visibleMapCenterY(size.height, topInset, _addAlarmSheetSize);
      final target = camera.screenOffsetToLatLng(Offset(size.width / 2, centerY));

      setState(() {
        _draftPoint = target;
        _isDraggingMap = true;
        _isSearchOpen = false;
      });
      _scheduleReverseGeocode(target);
    }
  }

  void _selectSearchResult(PlaceSearchResult result) {
    final point = LatLng(result.latitude, result.longitude);
    FocusScope.of(context).unfocus();
    _reverseGeocodeDebounce?.cancel();
    _reverseGeocodeToken++;

    setState(() {
      _isSearchOpen = false;
      _isResolvingPlace = false;
      _followUser = false;
      if (_isAddingAlarm) {
        _draftPoint = point;
        _draftPlaceName = result.shortName;
        _isDraggingMap = false;
      } else {
        _selectedAlarmId = null;
        _pickedPoint = point;
        _pickedPlaceName = result.shortName;
      }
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
          !_isAddingAlarm &&
          pos != null &&
          pos != previous?.currentPosition) {
        _moveCameraVisible(pos);
      }
    });

    final selectedAlarm = _selectedAlarmId == null
        ? null
        : alarms.where((a) => a.id == _selectedAlarmId).firstOrNull;
    final minSheetSize = _computeMinSheetSize(context);

    return PopScope(
      canPop: !_isAddingAlarm,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isAddingAlarm) {
          _exitAddAlarmMode();
        }
      },
      child: Scaffold(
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
                pickedPoint: _isAddingAlarm ? _draftPoint : _pickedPoint,
                previewRadiusMeters: _isAddingAlarm
                    ? _draftRadiusMeters
                    : AppConstants.defaultAlarmRadiusMeters,
                isAddingAlarm: _isAddingAlarm,
                isDraggingMap: _isDraggingMap,
                onMapTap: _onMapTap,
                onLongPress: (point) => _enterAddAlarmMode(initialPoint: point),
                onAlarmTap: (alarm) {
                  FocusScope.of(context).unfocus();
                  if (!_isAddingAlarm) _selectAlarm(alarm);
                },
                onPositionChanged: _onMapPositionChanged,
              ),
            ),
            MapActiveControls(
              sheetExtent: _sheetExtent,
              isTracking: monitorState.isTracking,
              hasUserPosition: monitorState.currentPosition != null,
              isSearchOpen: _isSearchOpen,
              isAddingAlarm: _isAddingAlarm,
              selectedAlarm: selectedAlarm,
              selectedAlarmDistance: selectedAlarm != null
                  ? monitorNotifier.distanceToAlarm(selectedAlarm)
                  : null,
              pickedPoint: _pickedPoint,
              pickedPlaceName: _pickedPlaceName,
              isResolvingPlace: _isResolvingPlace,
              onToggleSearch: () =>
                  setState(() => _isSearchOpen = !_isSearchOpen),
              onSelectSearchResult: _selectSearchResult,
              onZoomIn: () => _zoomBy(1.0),
              onZoomOut: () => _zoomBy(-1.0),
              onFitAllAlarms: () =>
                  _fitAllAlarms(alarms, monitorState.currentPosition),
              onToggleSelectedAlarm: (id) {
                ref.read(alarmListProvider.notifier).toggleAlarm(id);
                ref
                    .read(locationMonitorProvider.notifier)
                    .ensureBackgroundPermissionIfNeeded();
              },
              onTestSelectedAlarm: monitorNotifier.triggerTestAlarm,
              onEditSelectedAlarm: (alarm) =>
                  _enterAddAlarmMode(editingAlarm: alarm),
              onClearSelection: _clearMapSelection,
              onCreateAlarmAtPickedPoint: (point) => _enterAddAlarmMode(
                initialPoint: point,
                initialPlaceName: _pickedPlaceName,
              ),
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
              isAddingAlarm: _isAddingAlarm,
              addAlarmForm: AddAlarmSheetContent(
                isEditing: _editingAlarmId != null,
                selectedPoint: _draftPoint,
                placeName: _draftPlaceName,
                isResolvingAddress: _isResolvingPlace,
                radiusMeters: _draftRadiusMeters,
                selectedRingtone: _draftRingtone,
                selectedDuration: _draftDuration,
                isPreviewingRingtone: _isPreviewingRingtone,
                noteController: _noteController,
                onRadiusChanged: (v) => setState(() => _draftRadiusMeters = v),
                onRingtoneChanged: (v) {
                  setState(() => _draftRingtone = v);
                  if (_isPreviewingRingtone) {
                    ref.read(alarmAudioServiceProvider).previewRingtone(
                          v,
                          onFinished: () {
                            if (mounted) {
                              setState(() => _isPreviewingRingtone = false);
                            }
                          },
                        );
                  }
                },
                onToggleRingtonePreview: _toggleRingtonePreview,
                onDurationChanged: (v) => setState(() => _draftDuration = v),
              ),
              addAlarmFooter: AddAlarmSaveFooter(
                isEditing: _editingAlarmId != null,
                onSave: _saveDraftAlarm,
              ),
              distanceForAlarm: monitorNotifier.distanceToAlarm,
              onExpandSheet: () => _animateSheetTo(_maxSheetSize),
              onFocusAlarm: (alarm) =>
                  _selectAlarm(alarm, expandMidSheet: true),
              onToggleAlarm: (id) {
                ref.read(alarmListProvider.notifier).toggleAlarm(id);
                ref
                    .read(locationMonitorProvider.notifier)
                    .ensureBackgroundPermissionIfNeeded();
              },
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
              isAddingAlarm: _isAddingAlarm,
              onOpenMap: () => _openMapSheet(minSheetSize),
              onRecenterUser: _recenterToUser,
              onOpenSettings: () => context.push(AppRoutes.settings),
              onExitAddAlarm: _exitAddAlarmMode,
            ),
            AddAlarmMorphButton(
              sheetExtent: _sheetExtent,
              isVisible: !_isAddingAlarm,
              onPressed: () => _enterAddAlarmMode(),
            ),
          ],
        ),
      ),
    );
  }
}
