import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:napnap/core/constants/app_constants.dart';
import 'package:napnap/core/services/alarm_window_service.dart';
import 'package:napnap/core/theme/app_theme.dart';
import 'package:napnap/core/widgets/minimal_widgets.dart';
import 'package:napnap/features/settings/presentation/providers/settings_provider.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  Future<void> _showOptionPicker({
    required BuildContext context,
    required String title,
    required List<String> options,
    required String currentValue,
    required ValueChanged<String> onSelected,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 34,
                    height: 3.5,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                ...options.map((option) {
                  final selected = option == currentValue;
                  return InkWell(
                    onTap: () {
                      onSelected(option);
                      Navigator.of(context).pop();
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primarySoft
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            option,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight:
                                  selected ? FontWeight.w600 : FontWeight.w500,
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.textPrimary,
                            ),
                          ),
                          if (selected)
                            const Icon(
                              Icons.check_rounded,
                              size: 20,
                              color: AppColors.primary,
                            ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
          children: [
            // Header
            Row(
              children: [
                Material(
                  color: Colors.white,
                  shape: const CircleBorder(),
                  child: InkWell(
                    onTap: () => context.pop(),
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        size: 19,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pengaturan',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Baterai, suara, dan akurasi lokasi',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 26),

            // Section 1: BATERAI & LOKASI
            const _SectionLabel('BATERAI & LOKASI'),
            const SizedBox(height: 10),
            _SettingsCard(
              children: [
                _SettingsSwitchTile(
                  icon: Icons.battery_saver_rounded,
                  title: 'Mode Hemat Baterai',
                  subtitle:
                      'Kurangi pembaruan GPS saat masih jauh dari tujuan.',
                  value: settings.batterySaverMode,
                  onChanged: notifier.setBatterySaverMode,
                ),
                const _CardDivider(),
                _SettingsNavTile(
                  icon: Icons.gps_fixed_rounded,
                  title: 'Akurasi GPS',
                  subtitle: settings.gpsAccuracy,
                  onTap: () => _showOptionPicker(
                    context: context,
                    title: 'Akurasi GPS',
                    options: AppConstants.gpsAccuracyOptions,
                    currentValue: settings.gpsAccuracy,
                    onSelected: notifier.setGpsAccuracy,
                  ),
                ),
                if (AlarmWindowService.isAndroid) ...[
                  const _CardDivider(),
                  FutureBuilder<bool>(
                    future: AlarmWindowService.canUseFullScreenIntent(),
                    builder: (context, snapshot) {
                      final allowed = snapshot.data ?? true;
                      return _SettingsNavTile(
                        icon: Icons.screen_lock_portrait_rounded,
                        title: 'Popup Layar Terkunci',
                        subtitle: allowed
                            ? 'Diizinkan — tampil saat layar mati'
                            : 'Ketuk untuk izinkan popup di lock screen',
                        onTap: AlarmWindowService.openFullScreenIntentSettings,
                      );
                    },
                  ),
                ],
              ],
            ),
            const SizedBox(height: 22),

            // Section 2: SUARA & GETAR DEFAULT
            const _SectionLabel('SUARA & GETAR DEFAULT'),
            const SizedBox(height: 10),
            _SettingsCard(
              children: [
                _SettingsNavTile(
                  icon: Icons.music_note_rounded,
                  title: 'Nada Dering Default',
                  subtitle: settings.defaultRingtone,
                  onTap: () => _showOptionPicker(
                    context: context,
                    title: 'Nada Dering Default',
                    options: AppConstants.ringtoneOptions,
                    currentValue: settings.defaultRingtone,
                    onSelected: notifier.setDefaultRingtone,
                  ),
                ),
                const _CardDivider(),
                _SettingsNavTile(
                  icon: Icons.timer_outlined,
                  title: 'Durasi Alarm Default',
                  subtitle: settings.defaultDuration,
                  onTap: () => _showOptionPicker(
                    context: context,
                    title: 'Durasi Alarm Default',
                    options: AppConstants.durationOptions,
                    currentValue: settings.defaultDuration,
                    onSelected: notifier.setDefaultDuration,
                  ),
                ),
                const _CardDivider(),
                _SettingsSwitchTile(
                  icon: Icons.vibration_rounded,
                  title: 'Getar Saat Alarm Bunyi',
                  value: settings.vibrateOnAlarm,
                  onChanged: notifier.setVibrateOnAlarm,
                ),
                const _CardDivider(),
                _SettingsSwitchTile(
                  icon: Icons.volume_up_rounded,
                  title: 'Volume Bertahap',
                  subtitle:
                      'Naikkan volume perlahan agar bangun lebih nyaman.',
                  value: settings.gradualVolume,
                  onChanged: notifier.setGradualVolume,
                ),
              ],
            ),
            const SizedBox(height: 22),

            // Section 3: TENTANG APLIKASI
            const _SectionLabel('TENTANG APLIKASI'),
            const SizedBox(height: 10),
            _SettingsCard(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 15,
                  ),
                  child: Row(
                    children: [
                      const _LeadingIconBox(Icons.near_me_rounded),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppConstants.appName,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Aplikasi Alarm Berbasis Lokasi',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.subtleFill,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          AppConstants.appVersion,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
          color: AppColors.textTertiary,
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(children: children),
      ),
    );
  }
}

class _LeadingIconBox extends StatelessWidget {
  const _LeadingIconBox(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: AppColors.pageBackground,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        icon,
        size: 18,
        color: AppColors.textPrimary,
      ),
    );
  }
}

class _CardDivider extends StatelessWidget {
  const _CardDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      thickness: 1,
      indent: 62,
      endIndent: 16,
      color: AppColors.border,
    );
  }
}

class _SettingsSwitchTile extends StatelessWidget {
  const _SettingsSwitchTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          _LeadingIconBox(icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          MinimalSwitch(
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _SettingsNavTile extends StatelessWidget {
  const _SettingsNavTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            _LeadingIconBox(icon),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textTertiary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
