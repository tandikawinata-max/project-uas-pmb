import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/report.dart';
import '../models/report_followup.dart';
import '../repositories/location_repository.dart';
import '../repositories/report_repository.dart';

/// Provider state detail laporan dan riwayat catatan tindak lanjut.
class ReportDetailProvider extends ChangeNotifier {
  final ReportRepository _repository;
  final LocationRepository _locationRepository;

  ReportDetailProvider({
    ReportRepository? repository,
    LocationRepository? locationRepository,
  })  : _repository = repository ?? ReportRepository(),
        _locationRepository = locationRepository ?? LocationRepository();

  bool _isDisposed = false;
  bool _isLoading = false;
  String? _errorMessage;
  Report? _report;
  List<ReportFollowup> _followups = const <ReportFollowup>[];
  bool _isPetugas = false;
  ReporterSummary? _reporterSummary;
  String? _currentReportId;

  // --- State Jarak Lokasi Petugas ---
  LocationCoordinates? _petugasCoordinates;
  double? _distanceFromPetugasMeters;
  bool _isCalculatingDistance = false;
  String? _distanceErrorMessage;
  LocationFailureType? _distanceFailureType;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Report? get report => _report;
  List<ReportFollowup> get followups => _followups;
  bool get isPetugas => _isPetugas;
  ReporterSummary? get reporterSummary => _reporterSummary;
  String? get currentReportId => _currentReportId;

  LocationCoordinates? get petugasCoordinates => _petugasCoordinates;
  double? get distanceFromPetugasMeters => _distanceFromPetugasMeters;
  bool get isCalculatingDistance => _isCalculatingDistance;
  String? get distanceErrorMessage => _distanceErrorMessage;
  LocationFailureType? get distanceFailureType => _distanceFailureType;
  bool get hasDistanceLocationError => _distanceFailureType != null;

  String? get formattedDistanceFromPetugas {
    final meters = _distanceFromPetugasMeters;
    if (meters == null || !meters.isFinite || meters < 0) {
      return null;
    }
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    final km = meters / 1000;
    if (km >= 10 || (km * 10).round() % 10 == 0) {
      return '${km.toStringAsFixed(0)} km';
    }
    return '${km.toStringAsFixed(1)} km';
  }

  /// Estimasi waktu tempuh singkat berdasarkan jarak lurus ke titik laporan.
  String? get formattedEstimatedTravelTime {
    final meters = _distanceFromPetugasMeters;
    if (meters == null || !meters.isFinite || meters < 0) {
      return null;
    }
    if (meters < 1000) {
      final walkMinutes = (meters / 83.3).ceil().clamp(1, 59);
      return '~$walkMinutes mnt jalan kaki';
    }
    // Asumsi kecepatan rata-rata kendaraan patroli/motor ~30 km/jam (500 m/menit).
    final driveMinutes = (meters / 500).round().clamp(1, 999);
    if (driveMinutes < 60) {
      return '~$driveMinutes mnt berkendara';
    }
    final hours = driveMinutes ~/ 60;
    final remMinutes = driveMinutes % 60;
    if (remMinutes == 0) {
      return '~$hours jam berkendara';
    }
    return '~$hours jam $remMinutes mnt';
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  /// URL foto bukti perbaikan yang ditampilkan saat status laporan `Selesai`.
  String? get effectiveProofImageUrl {
    final directProof = _report?.proofImageUrl?.trim();
    if (directProof != null && directProof.isNotEmpty) {
      return directProof;
    }

    for (final item in _followups) {
      final followupProof = item.proofImageUrl?.trim();
      if (followupProof != null && followupProof.isNotEmpty) {
        return followupProof;
      }
    }
    return null;
  }

  /// Memuat detail laporan, riwayat tindak lanjut, dan peran pengguna aktif.
  Future<void> loadReportDetail(
    String reportId, {
    bool isRefresh = false,
  }) async {
    final trimmedId = reportId.trim();
    if (trimmedId.isEmpty) {
      _currentReportId = null;
      _report = null;
      _followups = const <ReportFollowup>[];
      _isPetugas = false;
      _reporterSummary = null;
      _resetDistanceState();
      _errorMessage = null;
      _isLoading = false;
      _safeNotify();
      return;
    }

    if (!isRefresh || _currentReportId != trimmedId) {
      _report = null;
      _followups = const <ReportFollowup>[];
      _isPetugas = false;
      _reporterSummary = null;
      _resetDistanceState();
    }

    _currentReportId = trimmedId;
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final reportFuture = _repository.fetchReportById(trimmedId);
      final followupsFuture = _repository.fetchReportFollowups(trimmedId);
      final roleFuture = _repository.fetchCurrentUserRole();

      final reportResult = await reportFuture;
      if (reportResult == null) {
        _report = null;
        _followups = const <ReportFollowup>[];
        _isPetugas = false;
        _reporterSummary = null;
        _resetDistanceState();
        return;
      }

      final followupsResult = await followupsFuture;
      final roleResult = await roleFuture;
      final isPetugasUser = (roleResult ?? '').trim().toLowerCase() == 'petugas';

      ReporterSummary? reporterSummaryResult;
      if (isPetugasUser && reportResult.userId.trim().isNotEmpty) {
        reporterSummaryResult = await _repository.fetchReporterSummary(
          reportResult.userId,
        );
      }

      _report = reportResult;
      _followups = followupsResult;
      _isPetugas = isPetugasUser;
      _reporterSummary = reporterSummaryResult;
    } catch (error) {
      _errorMessage = _cleanErrorMessage(error);
    } finally {
      _isLoading = false;
      _safeNotify();
    }

    if (_isPetugas && _report != null && _errorMessage == null) {
      unawaited(computePetugasDistance());
    }
  }

  void _resetDistanceState() {
    _petugasCoordinates = null;
    _distanceFromPetugasMeters = null;
    _isCalculatingDistance = false;
    _distanceErrorMessage = null;
    _distanceFailureType = null;
  }

  /// Mengambil lokasi GPS Petugas saat ini dan menghitung estimasi jarak ke laporan.
  Future<void> computePetugasDistance() async {
    final targetReport = _report;
    if (!_isPetugas || targetReport == null || _isCalculatingDistance) {
      return;
    }

    if (!targetReport.latitude.isFinite || !targetReport.longitude.isFinite) {
      _petugasCoordinates = null;
      _distanceFromPetugasMeters = null;
      _distanceErrorMessage = 'Koordinat laporan tidak valid untuk dihitung.';
      _distanceFailureType = null;
      _safeNotify();
      return;
    }

    _isCalculatingDistance = true;
    _distanceErrorMessage = null;
    _distanceFailureType = null;
    _safeNotify();

    try {
      final coords = await _locationRepository.getCurrentLocation();
      _petugasCoordinates = coords;
      _distanceFromPetugasMeters = _locationRepository.calculateDistanceMeters(
        startLatitude: coords.latitude,
        startLongitude: coords.longitude,
        endLatitude: targetReport.latitude,
        endLongitude: targetReport.longitude,
      );
    } on LocationException catch (error) {
      _petugasCoordinates = null;
      _distanceFromPetugasMeters = null;
      _distanceErrorMessage = error.message;
      _distanceFailureType = error.type;
    } catch (_) {
      _petugasCoordinates = null;
      _distanceFromPetugasMeters = null;
      _distanceErrorMessage =
          'Gagal menghitung jarak dari lokasi GPS Anda. Pastikan GPS aktif.';
      _distanceFailureType = LocationFailureType.unknown;
    } finally {
      _isCalculatingDistance = false;
      _safeNotify();
    }
  }

  /// Membuka pengaturan GPS atau pengaturan izin aplikasi untuk peran Petugas.
  Future<void> openDistanceLocationSettings() async {
    if (_distanceFailureType == LocationFailureType.serviceDisabled) {
      await _locationRepository.openLocationSettings();
    } else if (_distanceFailureType ==
            LocationFailureType.permissionDeniedForever ||
        _distanceFailureType == LocationFailureType.permissionDenied) {
      await _locationRepository.openAppSettings();
    }
  }

  /// Memuat ulang detail laporan yang sedang aktif.
  Future<void> refresh() async {
    final id = _currentReportId;
    if (id == null || id.isEmpty) {
      return;
    }
    await loadReportDetail(id, isRefresh: true);
  }

  /// Membersihkan state provider saat halaman tidak lagi membutuhkan data.
  void clear() {
    _isLoading = false;
    _errorMessage = null;
    _report = null;
    _followups = const <ReportFollowup>[];
    _isPetugas = false;
    _reporterSummary = null;
    _currentReportId = null;
    _resetDistanceState();
    _safeNotify();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  String _cleanErrorMessage(Object error) {
    final raw = error.toString().trim();
    if (raw.startsWith('Exception: ')) {
      return raw.substring('Exception: '.length);
    }
    return raw.isEmpty ? 'Gagal memuat detail laporan.' : raw;
  }
}
