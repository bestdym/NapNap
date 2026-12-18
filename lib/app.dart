import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:napnap/core/constants/app_constants.dart';
import 'package:napnap/core/router/app_router.dart';
import 'package:napnap/core/theme/app_theme.dart';
import 'package:napnap/features/alarm/presentation/providers/location_monitor_provider.dart';
import 'package:napnap/features/alarm/presentation/widgets/alarm_ringing_overlay.dart';

class NapNapApp extends ConsumerWidget {
  const NapNapApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final monitorState = ref.watch(locationMonitorProvider);
    final monitorNotifier = ref.read(locationMonitorProvider.notifier);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.light,
      routerConfig: router,
      builder: (context, child) {
        return Stack(
          children: [
            ?child,
            if (monitorState.ringingAlarm != null)
              Positioned.fill(
                child: AlarmRingingOverlay(
                  alarm: monitorState.ringingAlarm!,
                  distanceMeters: monitorState.ringingDistanceMeters,
                  isTest: monitorState.isTestRing,
                  onDismiss: monitorNotifier.dismissActiveAlarm,
                  onSnooze: monitorNotifier.snoozeActiveAlarm,
                ),
              ),
          ],
        );
      },
    );
  }
}
