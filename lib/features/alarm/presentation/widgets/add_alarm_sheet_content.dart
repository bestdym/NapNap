import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:napnap/core/constants/app_constants.dart';
import 'package:napnap/core/theme/app_theme.dart';

/// Konten form tambah/edit alarm lokasi untuk ditampilkan di dalam bottom sheet.
class AddAlarmSheetContent extends StatelessWidget {
  const AddAlarmSheetContent({
    super.key,
    required this.isEditing,
    required this.selectedPoint,
    required this.placeName,
    required this.isResolvingAddress,
    required this.radiusMeters,
    required this.selectedRingtone,
    required this.selectedDuration,
    required this.isPreviewingRingtone,
    required this.noteController,
    required this.onRadiusChanged,
    required this.onRingtoneChanged,
    required this.onToggleRingtonePreview,
    required this.onDurationChanged,
  });

  final bool isEditing;
  final LatLng selectedPoint;
  final String placeName;
  final bool isResolvingAddress;
  final double radiusMeters;
  final String selectedRingtone;
  final String selectedDuration;
  final bool isPreviewingRingtone;
  final TextEditingController noteController;
  final ValueChanged<double> onRadiusChanged;
  final ValueChanged<String> onRingtoneChanged;
  final VoidCallback onToggleRingtonePreview;
  final ValueChanged<String> onDurationChanged;

  Future<void> _pickCustomDuration(BuildContext context) async {
    final currentMatch = RegExp(r'(\d+)').firstMatch(selectedDuration);
    var minutes = int.tryParse(currentMatch?.group(1) ?? '') ?? 10;
    minutes = minutes.clamp(1, 30);

    final picked = await showDialog<int>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text(
                'Durasi Alarm Kustom',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$minutes Menit',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  Slider(
                    value: minutes.toDouble(),
                    min: 1,
                    max: 30,
                    divisions: 29,
                    onChanged: (v) =>
                        setDialogState(() => minutes = v.round()),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(minutes),
                  child: const Text('Pakai'),
                ),
              ],
            );
          },
        );
      },
    );

    if (picked != null) {
      onDurationChanged('$picked Menit');
    }
  }

  @override
  Widget build(BuildContext context) {
    final standardDurations =
        AppConstants.durationOptions.where((d) => d != 'Lainnya').toList();
    final isCustomDuration = !standardDurations.contains(selectedDuration);

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            isEditing ? 'Edit Alarm' : 'Tambah Alarm',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          _LocationSummaryBox(
            placeName:
                isResolvingAddress ? 'Mencari nama lokasi...' : placeName,
            point: selectedPoint,
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Radius Alarm',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${radiusMeters.round()} m',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppColors.primary,
              inactiveTrackColor: AppColors.subtleFill,
              thumbColor: AppColors.primary,
              overlayColor: AppColors.primary.withValues(alpha: 0.12),
              trackHeight: 3.5,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7.5),
            ),
            child: Slider(
              value: radiusMeters,
              min: AppConstants.minAlarmRadiusMeters,
              max: AppConstants.maxAlarmRadiusMeters,
              divisions: 95,
              onChanged: onRadiusChanged,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '50 m',
                  style: TextStyle(fontSize: 11.5, color: AppColors.textTertiary),
                ),
                Text(
                  '1.000 m',
                  style: TextStyle(fontSize: 11.5, color: AppColors.textTertiary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Nada Dering',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              TextButton.icon(
                key: const ValueKey('btn_preview_ringtone'),
                onPressed: onToggleRingtonePreview,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 28),
                ),
                icon: Icon(
                  isPreviewingRingtone
                      ? Icons.stop_rounded
                      : Icons.volume_up_rounded,
                  size: 16,
                ),
                label: Text(
                  isPreviewingRingtone ? 'Hentikan' : 'Putar',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AppConstants.ringtoneOptions
                .map(
                  (option) => _MinimalChip(
                    label: option,
                    isSelected: selectedRingtone == option,
                    onTap: () => onRingtoneChanged(option),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          const Text(
            'Durasi',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AppConstants.durationOptions.map((option) {
              if (option == 'Lainnya') {
                final label = isCustomDuration && selectedDuration != 'Lainnya'
                    ? 'Lainnya ($selectedDuration)'
                    : 'Lainnya';
                return _MinimalChip(
                  label: label,
                  isSelected: isCustomDuration,
                  onTap: () => _pickCustomDuration(context),
                );
              }
              return _MinimalChip(
                label: option,
                isSelected: selectedDuration == option,
                onTap: () => onDurationChanged(option),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          const Text(
            'Catatan',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: noteController,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'Opsional (mis. Turun di pintu selatan)',
              hintStyle: const TextStyle(
                fontSize: 13,
                color: AppColors.textTertiary,
              ),
              filled: true,
              fillColor: AppColors.pageBackground,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Footer tombol Simpan Alarm yang menempel rapi di bawah form sheet.
class AddAlarmSaveFooter extends StatelessWidget {
  const AddAlarmSaveFooter({
    super.key,
    required this.isEditing,
    required this.onSave,
  });

  final bool isEditing;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton(
            key: const ValueKey('btn_save_alarm'),
            onPressed: onSave,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
              ),
            ),
            child: Text(isEditing ? 'Simpan Perubahan' : 'Simpan Alarm'),
          ),
        ),
      ),
    );
  }
}

class _LocationSummaryBox extends StatelessWidget {
  const _LocationSummaryBox({
    required this.placeName,
    required this.point,
  });

  final String placeName;
  final LatLng point;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.pageBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.location_on_rounded,
              size: 18,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  placeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MinimalChip extends StatelessWidget {
  const _MinimalChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.ink : AppColors.subtleFill,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
