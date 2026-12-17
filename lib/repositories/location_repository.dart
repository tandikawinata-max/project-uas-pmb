import 'dart:async';

import 'package:geolocator/geolocator.dart';

/// Jenis kegagalan saat mengambil koordinat GPS perangkat.
enum LocationFailureType {
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  timeout,
  unknown,
}

/// Exception terstruktur untuk operasi GPS dan izin lokasi perangkat.
class LocationException implements Exception {
  final String message;
  final LocationFailureType type;

  const LocationException(
    this.message, {
    this.type = LocationFailureType.unknown,
  });

  bool get isServiceDisabled => type == LocationFailureType.serviceDisabled;

  bool get isPermissionDeniedForever =>
      type == LocationFailureType.permissionDeniedForever;

  @override
  String toString() => message;
}

/// Koordinat lokasi hasil pembacaan GPS perangkat.
class LocationCoordinates {
  final double latitude;
  final double longitude;
  final double? accuracyMeters;

  const LocationCoordinates({
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
  });
}

/// Repository untuk pengambilan koordinat GPS perangkat dan kalkulasi jarak.
class LocationRepository {
  static const Duration _gpsTimeout = Duration(seconds: 15);

  /// Memastikan layanan GPS aktif dan izin lokasi diberikan, lalu mengambil
  /// koordinat perangkat terkini tanpa mengunci bounding box wilayah tertentu.
  Future<LocationCoordinates> getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw const LocationException(
          'Layanan GPS perangkat sedang mati. Aktifkan GPS lalu coba lagi.',
          type: LocationFailureType.serviceDisabled,
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw const LocationException(
            'Izin lokasi ditolak. Izinkan akses lokasi agar koordinat laporan dapat dikunci.',
            type: LocationFailureType.permissionDenied,
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw const LocationException(
          'Izin lokasi ditolak permanen. Buka Pengaturan Aplikasi untuk mengaktifkan izin lokasi.',
          type: LocationFailureType.permissionDeniedForever,
        );
      }

      final position = await _acquirePosition();
      return LocationCoordinates(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: position.accuracy,
      );
    } on LocationException {
      rethrow;
    } on LocationServiceDisabledException {
      throw const LocationException(
        'Layanan GPS perangkat sedang mati. Aktifkan GPS lalu coba lagi.',
        type: LocationFailureType.serviceDisabled,
      );
    } on PermissionDeniedException {
      throw const LocationException(
        'Izin akses lokasi ditolak oleh perangkat.',
        type: LocationFailureType.permissionDenied,
      );
    } on TimeoutException {
      throw const LocationException(
        'Pengambilan koordinat GPS melebihi batas waktu. Pastikan sinyal GPS aktif lalu coba lagi.',
        type: LocationFailureType.timeout,
      );
    } catch (_) {
      throw const LocationException(
        'Gagal mengambil koordinat GPS perangkat. Silakan coba lagi.',
        type: LocationFailureType.unknown,
      );
    }
  }

  Future<Position> _acquirePosition() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: _gpsTimeout,
        ),
      );
    } on TimeoutException {
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) {
        return lastKnown;
      }
      rethrow;
    }
  }

  /// Membuka pengaturan lokasi/GPS perangkat.
  Future<bool> openLocationSettings() {
    return Geolocator.openLocationSettings();
  }

  /// Membuka pengaturan izin aplikasi pada sistem perangkat.
  Future<bool> openAppSettings() {
    return Geolocator.openAppSettings();
  }

  /// Menghitung jarak antar dua koordinat dalam satuan meter.
  double calculateDistanceMeters({
    required double startLatitude,
    required double startLongitude,
    required double endLatitude,
    required double endLongitude,
  }) {
    return Geolocator.distanceBetween(
      startLatitude,
      startLongitude,
      endLatitude,
      endLongitude,
    );
  }
}
