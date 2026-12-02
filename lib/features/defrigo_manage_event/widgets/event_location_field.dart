import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/theme/app_colors.dart';

class EventLocationField extends StatelessWidget {
  const EventLocationField({
    super.key,
    required this.controller,
    required this.onLocationSelected,
  });

  final TextEditingController controller;
  final ValueChanged<Position> onLocationSelected;

  Future<void> _getCurrentLocation(BuildContext context) async {
    try {
      final serviceEnabled =
          await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        throw const _EventLocationFailure(
          'Aktifkan GPS atau layanan lokasi perangkat.',
        );
      }

      var permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        throw const _EventLocationFailure('Izin lokasi belum diberikan.');
      }

      if (permission == LocationPermission.deniedForever) {
        throw const _EventLocationFailure(
          'Izin lokasi diblokir. Aktifkan melalui pengaturan perangkat.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
        ),
      );

      onLocationSelected(position);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lokasi GPS berhasil diambil.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on _EventLocationFailure catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Lokasi gagal diambil. Periksa GPS dan izin lokasi, lalu coba lagi.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Lokasi Kegiatan',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: 'Contoh: Gelora Bung Karno, Jakarta',
            prefixIcon: const Icon(
              Icons.location_on_outlined,
              color: AppColors.primary,
            ),
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Lokasi kegiatan wajib diisi.';
            }

            if (value.trim().length < 3) {
              return 'Lokasi minimal 3 karakter.';
            }

            return null;
          },
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _getCurrentLocation(context),
            icon: const Icon(Icons.my_location),
            label: const Text('Gunakan Lokasi GPS'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'GPS menyimpan koordinat lokasi. Nama tempat tetap dapat kamu isi atau ubah secara manual.',
          style: TextStyle(
            color: AppColors.mutedText,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _EventLocationFailure implements Exception {
  const _EventLocationFailure(this.message);

  final String message;
}
