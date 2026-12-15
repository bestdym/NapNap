import 'package:flutter/material.dart';
import 'package:napnap/core/theme/app_theme.dart';
import 'package:napnap/features/map/presentation/widgets/alarm_sheet_panel.dart';

/// Tombol utama di tengah bawah yang berubah mulus antara pill "Tambah Alarm" dan ikon "+".
class AddAlarmMorphButton extends StatelessWidget {
  const AddAlarmMorphButton({
    super.key,
    required this.sheetExtent,
    required this.isVisible,
    required this.onPressed,
  });

  final ValueNotifier<double> sheetExtent;
  final bool isVisible;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 24,
      child: SafeArea(
        top: false,
        child: IgnorePointer(
          ignoring: !isVisible,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            opacity: isVisible ? 1.0 : 0.0,
            child: AnimatedScale(
              duration: const Duration(milliseconds: 180),
              scale: isVisible ? 1.0 : 0.85,
              child: Center(
                child: ValueListenableBuilder<double>(
            valueListenable: sheetExtent,
            builder: (context, extent, _) {
              final fullProgress = AlarmSheetPanel.computeFullProgress(extent);
              final t = Curves.easeInOutCubic.transform(fullProgress);
              final labelOpacity = ((t - 0.35) / 0.65).clamp(0.0, 1.0);
              final plusIconOpacity = ((0.55 - t) / 0.55).clamp(0.0, 1.0);
              final buttonWidth = 58.0 + (110.0 * t);
              final buttonHeight = 58.0 - (4.0 * t);

              return Material(
                key: const ValueKey('btn_add_alarm_fab'),
                color: AppColors.primary,
                elevation: 4,
                shadowColor: Colors.black.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(29),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onPressed,
                  borderRadius: BorderRadius.circular(29),
                  child: SizedBox(
                    width: buttonWidth,
                    height: buttonHeight,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        OverflowBox(
                          maxWidth: 200,
                          minWidth: 0,
                          maxHeight: 58,
                          minHeight: 0,
                          child: Opacity(
                            key: const ValueKey('add_alarm_label'),
                            opacity: labelOpacity,
                            child: Transform.scale(
                              scale: 0.85 + (0.15 * labelOpacity),
                              child: const Text(
                                'Tambah Alarm',
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Opacity(
                          key: const ValueKey('btn_add_plus_icon'),
                          opacity: plusIconOpacity,
                          child: Transform.scale(
                            scale: 0.65 + (0.35 * plusIconOpacity),
                            child: const Icon(
                              Icons.add_rounded,
                              size: 30,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
