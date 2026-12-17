import 'package:flutter/foundation.dart';

import '../models/report.dart';
import '../repositories/location_repository.dart';
import '../repositories/report_repository.dart';

/// Provider state peta radar, laporan sekitar GPS, dan ringkasan statistik area.
class MapProvider extends ChangeNotifier {
  final ReportRepository _reportRepository;
  final LocationRepository _locationRepository;

  MapProvider({
    ReportRepository? reportRepository,
    LocationRepository? locationRepository,
  })  : _reportRepository = reportRepository ?? ReportRepository(),
        _locationRepository = locationRepository ?? LocationRepository();

  bool _isDisposed = false;

  // --- State Peta Radar (T10) ---
  List<Report> _reports = [];
  bool _isLoading = false;
  String? _errorMessage;
  String? _selectedStatus;
  String? _selectedSeverity;
  String? _selectedCategory;
  Report? _selectedReport;

  // --- State Lokasi Perangkat (Opsional pada Peta Radar & Dipakai T11) ---
  LocationCoordinates? _currentLocation;
  bool _isLocating = false;
  String? _locationNotice;

  List<Report> get allReports => List.unmodifiable(_reports);

  /// Daftar laporan dengan koordinat valid yang sesuai filter aktif pada peta.
  List<Report> get filteredReports {
    return List.unmodifiable(
      _reports.where((report) {
        if (!_hasValidCoordinates(report)) {
          return false;
        }
        if (_selectedStatus != null && report.status != _selectedStatus) {
          return false;
        }
        if (_selectedSeverity != null && report.severity != _selectedSeverity) {
          return false;
        }
        if (_selectedCategory != null && report.category != _selectedCategory) {
          return false;
        }
        return true;
      }),
    );
  }

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get selectedStatus => _selectedStatus;
  String? get selectedSeverity => _selectedSeverity;
  String? get selectedCategory => _selectedCategory;
  Report? get selectedReport => _selectedReport;

  LocationCoordinates? get currentLocation => _currentLocation;
  bool get isLocating => _isLocating;
  String? get locationNotice => _locationNotice;

  bool get hasActiveFilter =>
      _selectedStatus != null ||
      _selectedSeverity != null ||
      _selectedCategory != null;

  bool get isEmpty =>
      !_isLoading && _errorMessage == null && filteredReports.isEmpty;

  bool _hasValidCoordinates(Report report) {
    return report.latitude.isFinite &&
        report.longitude.isFinite &&
        report.latitude >= -90.0 &&
        report.latitude <= 90.0 &&
        report.longitude >= -180.0 &&
        report.longitude <= 180.0;
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '').trim();
  }

  /// Memuat seluruh data laporan untuk ditampilkan sebagai pin pada peta radar.
  Future<void> loadMapReports({bool refresh = false}) async {
    if (_isLoading && !refresh) {
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final fetched = await _reportRepository.fetchMapReports();
      _reports = fetched;

      if (_selectedReport != null) {
        final selectedId = _selectedReport!.id;
        final refreshedSelection = filteredReports
            .where((item) => item.id == selectedId)
            .cast<Report?>()
            .firstOrNull;
        _selectedReport = refreshedSelection;
      }
    } catch (error) {
      _errorMessage = _cleanError(error);
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  /// Mengambil koordinat GPS perangkat saat ini tanpa memblokir tampilan peta.
  Future<LocationCoordinates?> fetchUserLocation() async {
    if (_isLocating) {
      return _currentLocation;
    }

    _isLocating = true;
    _locationNotice = null;
    _safeNotify();

    try {
      final coords = await _locationRepository.getCurrentLocation();
      _currentLocation = coords;
      return coords;
    } on LocationException catch (error) {
      _locationNotice = error.message;
      return null;
    } catch (_) {
      _locationNotice =
          'Tidak dapat mengambil lokasi GPS saat ini. Pastikan GPS aktif.';
      return null;
    } finally {
      _isLocating = false;
      _safeNotify();
    }
  }

  void clearLocationNotice() {
    if (_locationNotice == null) return;
    _locationNotice = null;
    _safeNotify();
  }

  /// Memilih laporan saat marker ditekan untuk menampilkan preview singkat.
  void selectReport(Report? report) {
    if (_selectedReport?.id == report?.id) {
      return;
    }
    _selectedReport = report;
    _safeNotify();
  }

  /// Mengatur filter status laporan di peta (ketuk ulang untuk menonaktifkan).
  void setStatusFilter(String? status) {
    _selectedStatus = (_selectedStatus == status) ? null : status;
    _syncSelectionAfterFilter();
    _safeNotify();
  }

  /// Mengatur filter tingkat keparahan laporan di peta (ketuk ulang untuk nonaktif).
  void setSeverityFilter(String? severity) {
    _selectedSeverity = (_selectedSeverity == severity) ? null : severity;
    _syncSelectionAfterFilter();
    _safeNotify();
  }

  /// Mengatur filter kategori laporan di peta (ketuk ulang untuk menonaktifkan).
  void setCategoryFilter(String? category) {
    _selectedCategory = (_selectedCategory == category) ? null : category;
    _syncSelectionAfterFilter();
    _safeNotify();
  }

  /// Menghapus seluruh filter aktif pada peta radar.
  void clearFilters() {
    if (!hasActiveFilter) return;
    _selectedStatus = null;
    _selectedSeverity = null;
    _selectedCategory = null;
    _safeNotify();
  }

  void _syncSelectionAfterFilter() {
    if (_selectedReport == null) return;
    final stillVisible = filteredReports.any(
      (report) => report.id == _selectedReport!.id,
    );
    if (!stillVisible) {
      _selectedReport = null;
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
