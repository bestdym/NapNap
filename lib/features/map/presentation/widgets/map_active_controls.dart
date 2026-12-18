import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:napnap/core/services/geocoding_service.dart';
import 'package:napnap/core/theme/app_theme.dart';
import 'package:napnap/core/widgets/minimal_widgets.dart';
import 'package:napnap/features/alarm/domain/models/location_alarm.dart';
import 'package:napnap/features/map/presentation/widgets/alarm_sheet_panel.dart';
import 'package:napnap/features/map/presentation/widgets/map_hud_card.dart';
import 'package:napnap/features/map/presentation/widgets/map_search_bar.dart';

/// Overlay kontrol peta aktif (pencarian cepat, zoom, fit semua alarm, dan kartu HUD).
class MapActiveControls extends StatelessWidget {
  const MapActiveControls({
    super.key,
    required this.sheetExtent,
    required this.isTracking,
    required this.hasUserPosition,
    required this.isSearchOpen,
    required this.isAddingAlarm,
    required this.selectedAlarm,
    required this.selectedAlarmDistance,
    required this.pickedPoint,
    required this.pickedPlaceName,
    required this.isResolvingPlace,
    required this.onToggleSearch,
    required this.onSelectSearchResult,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onFitAllAlarms,
    required this.onToggleSelectedAlarm,
    required this.onTestSelectedAlarm,
    required this.onEditSelectedAlarm,
    required this.onClearSelection,
    required this.onCreateAlarmAtPickedPoint,
  });

  final ValueNotifier<double> sheetExtent;
  final bool isTracking;
  final bool hasUserPosition;
  final bool isSearchOpen;
  final bool isAddingAlarm;
  final LocationAlarm? selectedAlarm;
  final double? selectedAlarmDistance;
  final LatLng? pickedPoint;
  final String? pickedPlaceName;
  final bool isResolvingPlace;
  final VoidCallback onToggleSearch;
  final ValueChanged<PlaceSearchResult> onSelectSearchResult;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onFitAllAlarms;
  final ValueChanged<String> onToggleSelectedAlarm;
  final ValueChanged<LocationAlarm> onTestSelectedAlarm;
  final ValueChanged<LocationAlarm> onEditSelectedAlarm;
  final VoidCallback onClearSelection;
  final ValueChanged<LatLng> onCreateAlarmAtPickedPoint;

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final topInset = MediaQuery.paddingOf(context).top;

    return ValueListenableBuilder<double>(
      valueListenable: sheetExtent,
      builder: (context, extent, _) {
        final mapProgress = isAddingAlarm
            ? 1.0
            : (1.0 - AlarmSheetPanel.computeFullProgress(extent)).clamp(0.0, 1.0);
        if (mapProgress < 0.05) {
          return const SizedBox.shrink();
        }

        final controlsOpacity = ((mapProgress - 0.15) / 0.85).clamp(0.0, 1.0);
        final sheetTopOffset = (screenHeight * extent) + 12.0;
        final canFitCard = !isAddingAlarm &&
            (screenHeight - sheetTopOffset) > (topInset + 235.0);

        return IgnorePointer(
          ignoring: controlsOpacity < 0.25,
          child: Opacity(
            opacity: controlsOpacity,
            child: Stack(
              children: [
                if (isSearchOpen)
                  Positioned(
                    top: topInset + 64,
                    left: 16,
                    right: 68,
                    child: MapSearchBar(
                      onSelectPlace: onSelectSearchResult,
                      onClose: onToggleSearch,
                    ),
                  ),
                Positioned(
                  right: 16,
                  top: topInset + 64,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GlassSurface(
                        borderRadius: 20,
                        child: _MapIconButton(
                          buttonKey: const ValueKey('btn_map_search'),
                          icon: isSearchOpen
                              ? Icons.close_rounded
                              : Icons.search_rounded,
                          tooltip:
                              isSearchOpen ? 'Tutup pencarian' : 'Cari lokasi',
                          iconColor: isSearchOpen
                              ? AppColors.primary
                              : AppColors.textPrimary,
                          onTap: onToggleSearch,
                        ),
                      ),
                      const SizedBox(height: 8),
                      GlassSurface(
                        borderRadius: 20,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _MapIconButton(
                              buttonKey: const ValueKey('btn_map_zoom_in'),
                              icon: Icons.add_rounded,
                              tooltip: 'Perbesar peta',
                              onTap: onZoomIn,
                            ),
                            Container(
                              width: 24,
                              height: 1,
                              color: AppColors.border,
                            ),
                            _MapIconButton(
                              buttonKey: const ValueKey('btn_map_zoom_out'),
                              icon: Icons.remove_rounded,
                              tooltip: 'Perkecil peta',
                              onTap: onZoomOut,
                            ),
                          ],
                        ),
                      ),
                      if (!isAddingAlarm) ...[
                        const SizedBox(height: 8),
                        GlassSurface(
                          borderRadius: 20,
                          child: _MapIconButton(
                            buttonKey: const ValueKey('btn_map_fit_all'),
                            icon: Icons.fit_screen_rounded,
                            tooltip: 'Lihat semua alarm',
                            onTap: onFitAllAlarms,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (canFitCard)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: sheetTopOffset,
                    child: MapHudCard(
                      isTracking: isTracking,
                      hasUserPosition: hasUserPosition,
                      selectedAlarm: selectedAlarm,
                      selectedAlarmDistance: selectedAlarmDistance,
                      pickedPoint: pickedPoint,
                      pickedPlaceName: pickedPlaceName,
                      isResolvingPlace: isResolvingPlace,
                      onToggleSelectedAlarm: onToggleSelectedAlarm,
                      onTestSelectedAlarm: onTestSelectedAlarm,
                      onEditSelectedAlarm: onEditSelectedAlarm,
                      onClearSelection: onClearSelection,
                      onCreateAlarmAtPickedPoint: onCreateAlarmAtPickedPoint,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MapIconButton extends StatelessWidget {
  const _MapIconButton({
    required this.buttonKey,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.iconColor = AppColors.textPrimary,
  });

  final Key buttonKey;
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        key: buttonKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: 20, color: iconColor),
        ),
      ),
    );
  }
}
