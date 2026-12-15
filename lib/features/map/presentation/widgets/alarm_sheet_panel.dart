import 'package:flutter/material.dart';
import 'package:napnap/core/theme/app_theme.dart';
import 'package:napnap/features/alarm/domain/models/location_alarm.dart';
import 'package:napnap/features/alarm/presentation/widgets/alarm_card.dart';

/// Panel bottom sheet utama yang beralih mulus antara daftar alarm dan form tambah alarm.
class AlarmSheetPanel extends StatelessWidget {
  const AlarmSheetPanel({
    super.key,
    required this.sheetController,
    required this.sheetExtent,
    required this.scrollOffset,
    required this.alarms,
    required this.activeCount,
    required this.minSheetSize,
    required this.midSheetSize,
    required this.maxSheetSize,
    required this.isAddingAlarm,
    required this.addAlarmForm,
    required this.addAlarmFooter,
    required this.distanceForAlarm,
    required this.onExpandSheet,
    required this.onFocusAlarm,
    required this.onToggleAlarm,
    required this.onTestAlarm,
    required this.onDeleteAlarm,
  });

  /// Menghitung progres transisi dari bottom sheet (`0.0`) ke full listing (`1.0`).
  static double computeFullProgress(double extent) =>
      ((extent - 0.75) / 0.25).clamp(0.0, 1.0);

  final DraggableScrollableController sheetController;
  final ValueNotifier<double> sheetExtent;
  final ValueNotifier<double> scrollOffset;
  final List<LocationAlarm> alarms;
  final int activeCount;
  final double minSheetSize;
  final double midSheetSize;
  final double maxSheetSize;
  final bool isAddingAlarm;
  final Widget addAlarmForm;
  final Widget addAlarmFooter;
  final double? Function(LocationAlarm alarm) distanceForAlarm;
  final VoidCallback onExpandSheet;
  final ValueChanged<LocationAlarm> onFocusAlarm;
  final ValueChanged<String> onToggleAlarm;
  final ValueChanged<LocationAlarm> onTestAlarm;
  final ValueChanged<String> onDeleteAlarm;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final snapSizes = isAddingAlarm
        ? <double>[0.38, 0.54, 0.85]
        : <double>[minSheetSize, midSheetSize, maxSheetSize];

    return NotificationListener<DraggableScrollableNotification>(
      onNotification: (notification) {
        sheetExtent.value = notification.extent;
        return false;
      },
      child: DraggableScrollableSheet(
        controller: sheetController,
        initialChildSize: maxSheetSize,
        minChildSize: minSheetSize,
        maxChildSize: maxSheetSize,
        snap: true,
        snapSizes: snapSizes,
        builder: (context, scrollController) {
          return ValueListenableBuilder<double>(
            valueListenable: sheetExtent,
            builder: (context, extent, _) {
              final fullProgress =
                  isAddingAlarm ? 0.0 : computeFullProgress(extent);
              final sheetProgress = 1.0 - fullProgress;
              final titleFade = Curves.easeOutCubic.transform(sheetProgress);
              final sheetRadius = (isAddingAlarm ? 28.0 : 24.0) * sheetProgress;
              final addAlarmTopOverlap =
                  ((extent - 0.72) / 0.28).clamp(0.0, 1.0);
              final topHeaderClearance = isAddingAlarm
                  ? (topInset + 58.0) * addAlarmTopOverlap
                  : (topInset + 154.0) * fullProgress;

              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: isAddingAlarm
                      ? AppColors.sheetBackground
                      : AppColors.pageBackground,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(sheetRadius),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08 * sheetProgress),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: NotificationListener<ScrollNotification>(
                        onNotification: (scrollNotification) {
                          if (!isAddingAlarm &&
                              scrollNotification.depth == 0 &&
                              scrollNotification.metrics.axis ==
                                  Axis.vertical) {
                            final nextOffset = scrollNotification.metrics.pixels
                                .clamp(0.0, 72.0);
                            if ((nextOffset - scrollOffset.value).abs() > 0.5) {
                              scrollOffset.value = nextOffset;
                            }
                          }
                          return false;
                        },
                        child: CustomScrollView(
                          controller: scrollController,
                          physics: const ClampingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          slivers: isAddingAlarm
                              ? [
                                  SliverToBoxAdapter(
                                    child: AnimatedSwitcher(
                                      duration:
                                          const Duration(milliseconds: 180),
                                      child: Column(
                                        children: [
                                          SizedBox(height: topHeaderClearance),
                                          addAlarmForm,
                                        ],
                                      ),
                                    ),
                                  ),
                                ]
                              : _buildAlarmListSlivers(
                                  topHeaderClearance: topHeaderClearance,
                                  sheetProgress: sheetProgress,
                                  titleFade: titleFade,
                                ),
                        ),
                      ),
                    ),
                    if (isAddingAlarm) addAlarmFooter,
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  List<Widget> _buildAlarmListSlivers({
    required double topHeaderClearance,
    required double sheetProgress,
    required double titleFade,
  }) {
    return [
      SliverToBoxAdapter(
        child: Column(
          children: [
            SizedBox(height: topHeaderClearance),
            ClipRect(
              child: SizedBox(
                height: 26.0 * sheetProgress,
                width: double.infinity,
                child: Opacity(
                  key: const ValueKey('sheet_drag_handle'),
                  opacity: sheetProgress,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: sheetProgress > 0.2 ? onExpandSheet : null,
                    child: Center(
                      child: Transform.scale(
                        scaleX: 0.6 + (0.4 * sheetProgress),
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFFCBD5E1),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Opacity(
                    key: const ValueKey('alarm_list_title'),
                    opacity: titleFade,
                    child: Transform.scale(
                      scale: 0.88 + (0.12 * titleFade),
                      alignment: Alignment.centerLeft,
                      child: const Text(
                        'Daftar Alarm',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  Transform.scale(
                    scale: 0.94 + (0.06 * sheetProgress),
                    alignment: Alignment.centerRight,
                    child: Container(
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
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
        ),
      ),
      if (alarms.isEmpty)
        const SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: EdgeInsets.only(bottom: 100),
              child: Text(
                'Belum ada alarm lokasi.\nTekan Tambah Alarm untuk membuat.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
              ),
            ),
          ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 108),
          sliver: SliverList.separated(
            itemCount: alarms.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final alarm = alarms[index];
              return AlarmCard(
                key: ValueKey(alarm.id),
                alarm: alarm,
                distanceMeters: distanceForAlarm(alarm),
                onTap: () => onFocusAlarm(alarm),
                onToggle: () => onToggleAlarm(alarm.id),
                onTestAlarm: () => onTestAlarm(alarm),
                onDelete: () => onDeleteAlarm(alarm.id),
              );
            },
          ),
        ),
    ];
  }
}
