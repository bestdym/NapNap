import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:napnap/core/constants/app_constants.dart';
import 'package:napnap/core/services/geocoding_service.dart';
import 'package:napnap/core/theme/app_theme.dart';
import 'package:napnap/core/widgets/minimal_widgets.dart';
import 'package:napnap/features/alarm/presentation/providers/alarm_list_provider.dart';
import 'package:napnap/features/alarm/presentation/providers/location_monitor_provider.dart';
import 'package:napnap/features/settings/presentation/providers/settings_provider.dart';

class AddAlarmPage extends ConsumerStatefulWidget {
  const AddAlarmPage({super.key});

  @override
  ConsumerState<AddAlarmPage> createState() => _AddAlarmPageState();
}

class _AddAlarmPageState extends ConsumerState<AddAlarmPage> {
  final MapController _mapController = MapController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  late LatLng _selectedPoint;
  double _radiusMeters = AppConstants.defaultAlarmRadiusMeters;
  late String _selectedRingtone;
  late String _selectedDuration;

  List<PlaceSearchResult> _searchResults = const [];
  bool _isSearching = false;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    final userPos = ref.read(locationMonitorProvider).currentPosition;

    _selectedPoint = userPos ??
        const LatLng(
          AppConstants.defaultLatitude,
          AppConstants.defaultLongitude,
        );
    _selectedRingtone = settings.defaultRingtone;
    _selectedDuration = settings.defaultDuration;
    _locationController.text =
        userPos != null ? 'Lokasi Terpilih' : 'Stasiun Sudirman';
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _locationController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _searchDebounce?.cancel();
    if (query.trim().length < 2) {
      setState(() {
        _searchResults = const [];
        _isSearching = false;
      });
      return;
    }

    _searchDebounce = Timer(const Duration(milliseconds: 500), () {
      _performSearch(query);
    });
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().length < 2) return;
    setState(() => _isSearching = true);

    final results =
        await ref.read(geocodingServiceProvider).searchPlaces(query);
    if (!mounted) return;

    setState(() {
      _searchResults = results;
      _isSearching = false;
    });
  }

  void _selectSearchResult(PlaceSearchResult result) {
    final point = LatLng(result.latitude, result.longitude);
    FocusScope.of(context).unfocus();

    setState(() {
      _selectedPoint = point;
      _locationController.text = result.shortName;
      _searchResults = const [];
    });

    _mapController.move(point, 15.5);
  }

  Future<void> _onMapTap(LatLng point) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _selectedPoint = point;
      _searchResults = const [];
    });

    final placeName = await ref
        .read(geocodingServiceProvider)
        .reverseGeocode(point.latitude, point.longitude);

    if (!mounted || placeName == null) return;
    setState(() {
      _locationController.text = placeName;
    });
  }

  void _centerToUserLocation() {
    final userPos = ref.read(locationMonitorProvider).currentPosition;
    if (userPos == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Lokasi GPS Anda belum tersedia.'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }
    _onMapTap(userPos);
    _mapController.move(userPos, 15.5);
  }

  void _saveAlarm() {
    ref.read(alarmListProvider.notifier).addAlarm(
          title: _locationController.text,
          latitude: _selectedPoint.latitude,
          longitude: _selectedPoint.longitude,
          radiusMeters: _radiusMeters,
          ringtone: _selectedRingtone,
          duration: _selectedDuration,
          note: _noteController.text,
        );

    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final userPos = ref.watch(locationMonitorProvider).currentPosition;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final mapHeight = screenHeight * 0.37;

    return Scaffold(
      backgroundColor: AppColors.sheetBackground,
      body: Column(
        children: [
          // Bagian Atas: Peta Interaktif + Frosted Search Bar
          SizedBox(
            height: mapHeight,
            width: double.infinity,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _selectedPoint,
                    initialZoom: 15.0,
                    onTap: (_, point) => _onMapTap(point),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: AppConstants.osmTileUrl,
                      userAgentPackageName:
                          AppConstants.osmUserAgentPackageName,
                    ),
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: _selectedPoint,
                          radius: _radiusMeters,
                          useRadiusInMeter: true,
                          color: AppColors.primary.withValues(alpha: 0.14),
                          borderColor: AppColors.primary.withValues(alpha: 0.65),
                          borderStrokeWidth: 1.5,
                        ),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        if (userPos != null)
                          Marker(
                            point: userPos,
                            width: 28,
                            height: 28,
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFF0EA5E9)
                                    .withValues(alpha: 0.22),
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0284C7),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        Marker(
                          point: _selectedPoint,
                          width: 22,
                          height: 22,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.35),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // Hint Pill + Lokasi Saya di Bawah Peta
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 14,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const GlassSurface(
                        borderRadius: 16,
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        child: Text(
                          'Ketuk peta untuk pindah pin',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      GlassSurface(
                        borderRadius: 20,
                        child: InkWell(
                          onTap: _centerToUserLocation,
                          borderRadius: BorderRadius.circular(20),
                          child: const SizedBox(
                            width: 38,
                            height: 38,
                            child: Icon(
                              Icons.my_location_rounded,
                              size: 19,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Top Floating Glass Bar: Back Button + Search Input
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            GlassSurface(
                              borderRadius: 21,
                              child: InkWell(
                                onTap: () => context.pop(),
                                borderRadius: BorderRadius.circular(21),
                                child: const SizedBox(
                                  width: 42,
                                  height: 42,
                                  child: Icon(
                                    Icons.arrow_back_rounded,
                                    size: 20,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: GlassSurface(
                                borderRadius: 22,
                                child: SizedBox(
                                  height: 44,
                                  child: TextField(
                                    controller: _locationController,
                                    textInputAction: TextInputAction.search,
                                    onChanged: _onSearchChanged,
                                    onSubmitted: _performSearch,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textPrimary,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: 'Cari stasiun, jalan, lokasi...',
                                      hintStyle: const TextStyle(
                                        color: AppColors.textTertiary,
                                        fontSize: 13.5,
                                      ),
                                      prefixIcon: const Icon(
                                        Icons.search_rounded,
                                        size: 19,
                                        color: AppColors.textSecondary,
                                      ),
                                      suffixIcon: _isSearching
                                          ? const Padding(
                                              padding: EdgeInsets.all(13),
                                              child: SizedBox(
                                                width: 15,
                                                height: 15,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                ),
                                              ),
                                            )
                                          : null,
                                      border: InputBorder.none,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        vertical: 11,
                                        horizontal: 12,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        // Dropdown hasil pencarian lokasi
                        if (_searchResults.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.only(top: 8, left: 52),
                            constraints: const BoxConstraints(maxHeight: 165),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppColors.border),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.ink.withValues(alpha: 0.1),
                                  blurRadius: 18,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: ListView.separated(
                                shrinkWrap: true,
                                padding: EdgeInsets.zero,
                                itemCount: _searchResults.length,
                                separatorBuilder: (_, _) => const Divider(
                                  height: 1,
                                  color: AppColors.border,
                                ),
                                itemBuilder: (context, index) {
                                  final item = _searchResults[index];
                                  return ListTile(
                                    dense: true,
                                    leading: const Icon(
                                      Icons.location_on_outlined,
                                      size: 18,
                                      color: AppColors.primary,
                                    ),
                                    title: Text(
                                      item.shortName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    subtitle: Text(
                                      item.displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    onTap: () => _selectSearchResult(item),
                                  );
                                },
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Bagian Bawah: Form Minimalis Putih Bersih
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.sheetBackground,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.ink.withValues(alpha: 0.05),
                    blurRadius: 20,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 34,
                      height: 3.5,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(22, 18, 22, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header Radius Alarm + Pill Meter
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
                                    '${_radiusMeters.round()} m',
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

                            // Thin Minimal Slider
                            SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                activeTrackColor: AppColors.primary,
                                inactiveTrackColor: AppColors.subtleFill,
                                thumbColor: AppColors.primary,
                                overlayColor:
                                    AppColors.primary.withValues(alpha: 0.12),
                                trackHeight: 3.5,
                                thumbShape: const RoundSliderThumbShape(
                                  enabledThumbRadius: 7.5,
                                ),
                              ),
                              child: Slider(
                                value: _radiusMeters,
                                min: AppConstants.minAlarmRadiusMeters,
                                max: AppConstants.maxAlarmRadiusMeters,
                                divisions: 95,
                                onChanged: (value) {
                                  setState(() {
                                    _radiusMeters = value;
                                  });
                                },
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 4),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '50 m',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textTertiary,
                                    ),
                                  ),
                                  Text(
                                    '1.000 m',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textTertiary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Nada Dering
                            const Text(
                              'Nada Dering',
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
                              children: AppConstants.ringtoneOptions
                                  .map(
                                    (option) => _MinimalChip(
                                      label: option,
                                      isSelected: _selectedRingtone == option,
                                      onTap: () {
                                        setState(() {
                                          _selectedRingtone = option;
                                        });
                                      },
                                    ),
                                  )
                                  .toList(),
                            ),
                            const SizedBox(height: 20),

                            // Durasi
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
                              children: AppConstants.durationOptions
                                  .map(
                                    (option) => _MinimalChip(
                                      label: option,
                                      isSelected: _selectedDuration == option,
                                      onTap: () {
                                        setState(() {
                                          _selectedDuration = option;
                                        });
                                      },
                                    ),
                                  )
                                  .toList(),
                            ),
                            const SizedBox(height: 20),

                            // Catatan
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
                              controller: _noteController,
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: AppColors.textPrimary,
                              ),
                              decoration: InputDecoration(
                                hintText:
                                    'Opsional (mis. Turun di pintu selatan)',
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
                      ),
                    ),

                    // Tombol Simpan Alarm
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
                      child: SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          onPressed: _saveAlarm,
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
                          child: const Text('Simpan Alarm'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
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
