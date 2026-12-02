import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../data/nearby_locations.dart';

class DeviceLocationService {
  const DeviceLocationService();

  Future<NearbyLocation> getCurrentLocation() async {
    try {
      return await _readCurrentLocation();
    } on DeviceLocationException {
      rethrow;
    } catch (_) {
      throw const DeviceLocationException(
        'Lokasi gagal diambil. Periksa GPS dan izin lokasi, lalu coba lagi.',
      );
    }
  }

  Future<NearbyLocation> _readCurrentLocation() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      throw const DeviceLocationException(
        'Aktifkan GPS atau layanan lokasi perangkat terlebih dahulu.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const DeviceLocationException('Izin lokasi belum diberikan.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const DeviceLocationException(
        'Izin lokasi diblokir. Aktifkan kembali dari pengaturan perangkat.',
      );
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
        ),
      ).timeout(const Duration(seconds: 6));
      return NearbyLocation(
        name: 'Posisi GPS terbaru',
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } on TimeoutException {
      final lastKnownPosition = await Geolocator.getLastKnownPosition();
      if (lastKnownPosition != null) {
        return NearbyLocation(
          name: 'Lokasi terakhir perangkat',
          latitude: lastKnownPosition.latitude,
          longitude: lastKnownPosition.longitude,
        );
      }
      throw const DeviceLocationException(
        'Lokasi belum ditemukan. Coba nyalakan GPS atau pilih daerah secara manual.',
      );
    }
  }
}

class DeviceLocationException implements Exception {
  const DeviceLocationException(this.message);

  final String message;
}
