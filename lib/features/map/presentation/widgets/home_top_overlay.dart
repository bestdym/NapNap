import 'package:flutter/material.dart';
import 'package:napnap/core/constants/app_constants.dart';
import 'package:napnap/core/theme/app_theme.dart';
import 'package:napnap/features/map/presentation/widgets/alarm_sheet_panel.dart';

/// Header overlay atas: logo "Nap Nap" dinamis ala One UI + tombol "Buka Maps"/GPS & Pengaturan.
class HomeTopOverlay extends StatelessWidget {
  const HomeTopOverlay({
    super.key,
    required this.sheetExtent,
    required this.scrollOffset,
    required this.isTracking,
    required this.hasUserPosition,
    required this.isFollowingUser,
    required this.isAddingAlarm,
    required this.onOpenMap,
    required this.onRecenterUser,
    required this.onOpenSettings,
    required this.onExitAddAlarm,
  });

  final ValueNotifier<double> sheetExtent;
  final ValueNotifier<double> scrollOffset;
  final bool isTracking;
  final bool hasUserPosition;
  final bool isFollowingUser;
  final bool isAddingAlarm;
  final VoidCallback onOpenMap;
  final VoidCallback onRecenterUser;
  final VoidCallback onOpenSettings;
  final VoidCallback onExitAddAlarm;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

    return Stack(
      children: [
        // Brand pill "Nap Nap" yang bergerak & membesar/mengecil saat scroll/drag
        ListenableBuilder(
          listenable: Listenable.merge([sheetExtent, scrollOffset]),
          builder: (context, _) {
            final fullProgress =
                AlarmSheetPanel.computeFullProgress(sheetExtent.value);
            final scrollCollapse = (scrollOffset.value / 72.0).clamp(0.0, 1.0);
            final heroProgress =
                (fullProgress * (1.0 - scrollCollapse)).clamp(0.0, 1.0);
            final easedHero = Curves.easeInOutCubic.transform(heroProgress);
            final addAlarmBackdrop = isAddingAlarm
                ? ((sheetExtent.value - 0.72) / 0.28).clamp(0.0, 1.0)
                : 0.0;
            final listBackdrop = (fullProgress * scrollCollapse).clamp(0.0, 1.0);
            final backdropAlpha =
                addAlarmBackdrop > listBackdrop ? addAlarmBackdrop : listBackdrop;
            final backdropColor = isAddingAlarm
                ? AppColors.sheetBackground
                : AppColors.pageBackground;

            final pillAlignment = Alignment.lerp(
              Alignment.topLeft,
              Alignment.topCenter,
              easedHero,
            )!;
            final pillScale = 1.0 + (0.42 * easedHero);
            final pillTop = topInset + 12.0 + (72.0 * easedHero);

            return Stack(
              children: [
                if (backdropAlpha > 0.01)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: topInset + 72.0,
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [0.0, 0.72, 1.0],
                            colors: [
                              backdropColor.withValues(alpha: backdropAlpha),
                              backdropColor
                                  .withValues(alpha: backdropAlpha * 0.92),
                              backdropColor.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  top: pillTop,
                  left: 16,
                  right: 16,
                  child: IgnorePointer(
                    ignoring: isAddingAlarm,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 180),
                      opacity: isAddingAlarm ? 0.0 : 1.0,
                      child: Align(
                        key: const ValueKey('brand_pill_align'),
                        alignment: pillAlignment,
                        child: Transform.scale(
                          key: const ValueKey('brand_pill_scale'),
                          scale: pillScale,
                          alignment: pillAlignment,
                          child: _BrandPill(
                            isTracking: isTracking,
                            easedHero: easedHero,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (isAddingAlarm)
                  Positioned(
                    top: 0,
                    left: 0,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 16, top: 12),
                        child: Tooltip(
                          message: 'Kembali',
                          child: Material(
                            color: Colors.white,
                            shape: const CircleBorder(),
                            elevation: 3,
                            shadowColor: Colors.black.withValues(alpha: 0.12),
                            child: InkWell(
                              key: const ValueKey('btn_exit_add_alarm'),
                              onTap: onExitAddAlarm,
                              customBorder: const CircleBorder(),
                              child: const SizedBox(
                                width: 40,
                                height: 40,
                                child: Icon(
                                  Icons.arrow_back_rounded,
                                  size: 20,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),

        // Tombol kanan atas: Buka Maps <-> Lokasi Saya & Pengaturan
        Positioned(
          top: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: ValueListenableBuilder<double>(
                valueListenable: sheetExtent,
                builder: (context, extent, _) {
                  final fullProgress = isAddingAlarm
                      ? 0.0
                      : AlarmSheetPanel.computeFullProgress(extent);
                  final t = Curves.easeInOutCubic.transform(fullProgress);
                  final mapLabelOpacity = ((t - 0.35) / 0.65).clamp(0.0, 1.0);
                  final gpsIconOpacity = ((0.55 - t) / 0.55).clamp(0.0, 1.0);
                  final buttonWidth = 40.0 + (68.0 * t);
                  final isFullMode = t > 0.5;

                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Tooltip(
                        message: isFullMode ? 'Buka Maps' : 'Lokasi saya',
                        child: Material(
                          color: Colors.white,
                          elevation: 3,
                          shadowColor: Colors.black.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            key: const ValueKey('btn_map_or_recenter'),
                            onTap: isFullMode ? onOpenMap : onRecenterUser,
                            borderRadius: BorderRadius.circular(20),
                            child: SizedBox(
                              width: buttonWidth,
                              height: 40,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  OverflowBox(
                                    maxWidth: 108,
                                    minWidth: 0,
                                    maxHeight: 40,
                                    minHeight: 0,
                                    child: Opacity(
                                      key: const ValueKey(
                                        'btn_open_map_label',
                                      ),
                                      opacity: mapLabelOpacity,
                                      child: Transform.scale(
                                        scale: 0.85 + (0.15 * mapLabelOpacity),
                                        child: const Text(
                                          'Buka Maps',
                                          maxLines: 1,
                                          softWrap: false,
                                          style: TextStyle(
                                            color: AppColors.primary,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Opacity(
                                    key: const ValueKey('btn_recenter_icon'),
                                    opacity: gpsIconOpacity,
                                    child: Transform.scale(
                                      scale: 0.65 + (0.35 * gpsIconOpacity),
                                      child: Icon(
                                        Icons.my_location_rounded,
                                        size: 20,
                                        color: isFollowingUser || hasUserPosition
                                            ? AppColors.primary
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Tooltip(
                        message: 'Pengaturan',
                        child: Material(
                          color: Colors.white,
                          shape: const CircleBorder(),
                          elevation: 3,
                          shadowColor: Colors.black.withValues(alpha: 0.12),
                          child: InkWell(
                            onTap: onOpenSettings,
                            customBorder: const CircleBorder(),
                            child: const SizedBox(
                              width: 40,
                              height: 40,
                              child: Icon(
                                Icons.settings_outlined,
                                size: 20,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BrandPill extends StatelessWidget {
  const _BrandPill({
    required this.isTracking,
    required this.easedHero,
  });

  final bool isTracking;
  final double easedHero;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08 + (0.04 * easedHero)),
            blurRadius: 12 + (6 * easedHero),
            offset: Offset(0, 3 + (2 * easedHero)),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: isTracking ? AppColors.liveGreen : AppColors.primary,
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
    );
  }
}
