import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../data/nearby_locations.dart';

class ActivityLocationFilter extends StatelessWidget {
  const ActivityLocationFilter({
    super.key,
    required this.selectedLocation,
    required this.onLocationSelected,
    required this.radiusKm,
    required this.onRadiusChanged,
    required this.isUsingDeviceLocation,
    this.deviceLocation,
    required this.isLocating,
    required this.onUseDeviceLocation,
    required this.onClearDeviceLocation,
  });

  final String? selectedLocation;
  final ValueChanged<String?> onLocationSelected;
  final double radiusKm;
  final ValueChanged<double> onRadiusChanged;
  final bool isUsingDeviceLocation;
  final NearbyLocation? deviceLocation;
  final bool isLocating;
  final VoidCallback onUseDeviceLocation;
  final VoidCallback onClearDeviceLocation;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Cari di sekitar',
            style: TextStyle(
              color: AppColors.mutedText,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: isLocating ? null : onUseDeviceLocation,
            icon: isLocating
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    isUsingDeviceLocation
                        ? Icons.my_location
                        : Icons.my_location_outlined,
                  ),
            label: Text(
              isLocating
                  ? 'Mencari lokasi...'
                  : isUsingDeviceLocation
                  ? 'Posisi saya aktif'
                  : 'Gunakan lokasi saya',
            ),
          ),
          const SizedBox(height: 8),
          if (isUsingDeviceLocation && deviceLocation != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.gps_fixed_rounded,
                    color: AppColors.primary,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          deviceLocation!.name == 'Posisi GPS terbaru'
                              ? 'Menggunakan posisi GPS terbaru'
                              : 'Menggunakan lokasi terakhir perangkat',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          '${deviceLocation!.latitude.toStringAsFixed(5)}, '
                          '${deviceLocation!.longitude.toStringAsFixed(5)}',
                          style: const TextStyle(
                            color: AppColors.mutedText,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Matikan lokasi GPS',
                    onPressed: onClearDeviceLocation,
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          DropdownButtonFormField<String?>(
            key: ValueKey(selectedLocation),
            initialValue: selectedLocation,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.location_on_outlined),
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
            hint: Text(
              isUsingDeviceLocation
                  ? 'Atau pilih daerah manual'
                  : 'Pilih daerah',
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Semua daerah'),
              ),
              ...nearbyLocations.map(
                (location) => DropdownMenuItem<String?>(
                  value: location.name,
                  child: Text(location.name),
                ),
              ),
            ],
            onChanged: (location) {
              onLocationSelected(location);
            },
          ),
          const SizedBox(height: 8),
          Builder(
            builder: (context) {
              final isLocationSelected =
                  isUsingDeviceLocation || selectedLocation != null;
              return Column(
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.radar,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'Radius',
                        style: TextStyle(
                          color: AppColors.text,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        isLocationSelected
                            ? '${radiusKm.round()} km'
                            : 'Pilih lokasi dulu',
                        style: TextStyle(
                          color: isLocationSelected
                              ? AppColors.primary
                              : AppColors.mutedText,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: radiusKm,
                    min: 1,
                    max: 20,
                    divisions: 19,
                    label: '${radiusKm.round()} km',
                    activeColor: AppColors.primary,
                    onChanged: isLocationSelected ? onRadiusChanged : null,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
