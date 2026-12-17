import 'package:flutter/foundation.dart';

import '../models/report.dart';
import '../repositories/location_repository.dart';
import '../repositories/report_repository.dart';

/// Provider state feed laporan terbaru, pencarian/filter, dan riwayat laporan saya.
class FeedProvider extends ChangeNotifier {
  final ReportRepository _repository;
  final LocationRepository _locationRepository;

  FeedProvider({
    ReportRepository? repository,
    LocationRepository? locationRepository,
  })  : _repository = repository ?? ReportRepository(),
        _locationRepository = locationRepository ?? LocationRepository();

  bool _isDisposed = false;

  // --- State Home Feed ---
  List<Report> _reports = [];
  bool _isLoading = false;
  String? _errorMessage;
  String? _selectedCategory;
  String? _selectedStatus;
  int _pendingReportsCount = 0;

  // --- State Urutan Jarak GPS Petugas ---
  bool _isPetugasDistanceMode = false;
  LocationCoordinates? _petugasLocation;
  Map<String, double> _reportDistancesMeters = {};
  LocationFailureType? _locationFailureType;
  String? _locationErrorMessage;

  List<Report> get reports => List.unmodifiable(_reports);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get selectedCategory => _selectedCategory;
  String? get selectedStatus => _selectedStatus;
  int get pendingReportsCount => _pendingReportsCount;

  bool get isPetugasDistanceMode => _isPetugasDistanceMode;
  LocationCoordinates? get petugasLocation => _petugasLocation;
  LocationFailureType? get locationFailureType => _locationFailureType;
  String? get locationErrorMessage => _locationErrorMessage;
  bool get hasLocationError => _locationFailureType != null;

  double? distanceMetersForReport(String reportId) =>
      _reportDistancesMeters[reportId];

  String? formattedDistanceForReport(String reportId) {
    final meters = _reportDistancesMeters[reportId];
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

  // --- State Search & Filter ---
  List<Report> _searchResults = [];
  bool _isSearching = false;
  String? _searchErrorMessage;
  String _searchQuery = '';
  String? _searchCategory;
  String? _searchSeverity;
  String? _searchStatus;

  List<Report> get searchResults => List.unmodifiable(_searchResults);
  bool get isSearching => _isSearching;
  String? get searchErrorMessage => _searchErrorMessage;
  String get searchQuery => _searchQuery;
  String? get searchCategory => _searchCategory;
  String? get searchSeverity => _searchSeverity;
  String? get searchStatus => _searchStatus;
  bool get hasActiveSearchFilters =>
      _searchQuery.isNotEmpty ||
      _searchCategory != null ||
      _searchSeverity != null ||
      _searchStatus != null;

  // --- State My Reports ---
  List<Report> _myReports = [];
  bool _isLoadingMyReports = false;
  String? _myReportsErrorMessage;
  String? _myReportsStatusFilter;

  List<Report> get myReports => List.unmodifiable(_myReports);
  bool get isLoadingMyReports => _isLoadingMyReports;
  String? get myReportsErrorMessage => _myReportsErrorMessage;
  String? get myReportsStatusFilter => _myReportsStatusFilter;

  List<Report> get filteredMyReports {
    if (_myReportsStatusFilter == null) {
      return List.unmodifiable(_myReports);
    }
    return List.unmodifiable(
      _myReports.where((report) => report.status == _myReportsStatusFilter),
    );
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  // ==================== HOME FEED ====================

  /// Memuat daftar laporan untuk Home Feed sesuai filter cepat yang aktif.
  /// Untuk peran Petugas ([sortByNearestGps] = true), GPS wajib aktif dan daftar
  /// diurutkan dari jarak terdekat ke terjauh.
  Future<void> loadLatestReports({bool? sortByNearestGps}) async {
    if (_isLoading) return;

    if (sortByNearestGps != null) {
      _isPetugasDistanceMode = sortByNearestGps;
    }

    _isLoading = true;
    _errorMessage = null;
    _locationFailureType = null;
    _locationErrorMessage = null;
    _safeNotify();

    try {
      await _fetchAndSortFeed();
    } catch (error) {
      _errorMessage = _cleanError(error);
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  /// Memuat ulang daftar laporan (pull-to-refresh).
  Future<void> refreshReports({bool? sortByNearestGps}) async {
    if (sortByNearestGps != null) {
      _isPetugasDistanceMode = sortByNearestGps;
    }

    _errorMessage = null;
    _locationFailureType = null;
    _locationErrorMessage = null;
    try {
      await _fetchAndSortFeed();
    } catch (error) {
      _errorMessage = _cleanError(error);
    } finally {
      _safeNotify();
    }
  }

  Future<void> _fetchAndSortFeed() async {
    if (_isPetugasDistanceMode) {
      LocationCoordinates coords;
      try {
        coords = await _locationRepository.getCurrentLocation();
      } on LocationException catch (error) {
        _locationFailureType = error.type;
        _locationErrorMessage = error.message;
        _petugasLocation = null;
        _reportDistancesMeters = {};
        _reports = [];
        return;
      } catch (_) {
        _locationFailureType = LocationFailureType.unknown;
        _locationErrorMessage =
            'Gagal mengambil koordinat GPS Petugas. Pastikan GPS aktif lalu coba lagi.';
        _petugasLocation = null;
        _reportDistancesMeters = {};
        _reports = [];
        return;
      }

      _petugasLocation = coords;

      final fetched = await _repository.fetchReports(
        category: _selectedCategory,
        status: _selectedStatus,
      );
      if (_selectedCategory == null && _selectedStatus == null) {
        _pendingReportsCount =
            fetched.where((report) => report.status == 'Menunggu').length;
      }

      final distances = <String, double>{};
      for (final report in fetched) {
        if (report.latitude.isFinite && report.longitude.isFinite) {
          distances[report.id] = _locationRepository.calculateDistanceMeters(
            startLatitude: coords.latitude,
            startLongitude: coords.longitude,
            endLatitude: report.latitude,
            endLongitude: report.longitude,
          );
        }
      }

      final sorted = List<Report>.from(fetched)
        ..sort((a, b) {
          final da = distances[a.id] ?? double.infinity;
          final db = distances[b.id] ?? double.infinity;
          return da.compareTo(db);
        });

      _reportDistancesMeters = distances;
      _reports = sorted;
      return;
    }

    _petugasLocation = null;
    _reportDistancesMeters = {};

    final fetched = await _repository.fetchReports(
      category: _selectedCategory,
      status: _selectedStatus,
    );
    _reports = fetched;
    if (_selectedCategory == null && _selectedStatus == null) {
      _pendingReportsCount =
          fetched.where((report) => report.status == 'Menunggu').length;
    }
  }

  /// Membuka pengaturan GPS atau pengaturan izin aplikasi dari Home Feed.
  Future<void> openLocationSettingsForFeed() async {
    if (_locationFailureType == LocationFailureType.serviceDisabled) {
      await _locationRepository.openLocationSettings();
    } else if (_locationFailureType ==
            LocationFailureType.permissionDeniedForever ||
        _locationFailureType == LocationFailureType.permissionDenied) {
      await _locationRepository.openAppSettings();
    }
  }

  /// Mengatur filter cepat kategori pada Home Feed.
  Future<void> setFeedCategoryFilter(String? category) async {
    _selectedCategory = (_selectedCategory == category) ? null : category;
    await loadLatestReports();
  }

  /// Mengatur filter cepat status pada Home Feed.
  Future<void> setFeedStatusFilter(String? status) async {
    _selectedStatus = (_selectedStatus == status) ? null : status;
    await loadLatestReports();
  }

  /// Menghapus seluruh filter cepat pada Home Feed.
  Future<void> clearFeedFilters() async {
    if (_selectedCategory == null && _selectedStatus == null) return;
    _selectedCategory = null;
    _selectedStatus = null;
    await loadLatestReports();
  }

  // ==================== SEARCH & FILTER ====================

  /// Menjalankan pencarian dan filter multi-kriteria.
  Future<void> searchReports({
    String? query,
    String? category,
    String? severity,
    String? status,
  }) async {
    if (query != null) {
      _searchQuery = query.trim();
    }
    _searchCategory = category;
    _searchSeverity = severity;
    _searchStatus = status;

    _isSearching = true;
    _searchErrorMessage = null;
    _safeNotify();

    try {
      _searchResults = await _repository.fetchReports(
        query: _searchQuery,
        category: _searchCategory,
        severity: _searchSeverity,
        status: _searchStatus,
      );
    } catch (error) {
      _searchErrorMessage = _cleanError(error);
    } finally {
      _isSearching = false;
      _safeNotify();
    }
  }

  /// Mereset kata kunci pencarian dan semua filter aktif lalu memuat ulang hasil.
  Future<void> resetSearchFilters() async {
    _searchQuery = '';
    _searchCategory = null;
    _searchSeverity = null;
    _searchStatus = null;
    await searchReports(query: '');
  }

  // ==================== MY REPORTS ====================

  /// Memuat daftar laporan milik pengguna yang sedang login.
  Future<void> loadMyReports({String? userId}) async {
    if (_isLoadingMyReports) return;

    _isLoadingMyReports = true;
    _myReportsErrorMessage = null;
    _safeNotify();

    try {
      _myReports = await _repository.fetchMyReports(userId: userId);
    } catch (error) {
      _myReportsErrorMessage = _cleanError(error);
    } finally {
      _isLoadingMyReports = false;
      _safeNotify();
    }
  }

  /// Memuat ulang riwayat laporan saya (pull-to-refresh).
  Future<void> refreshMyReports({String? userId}) async {
    _myReportsErrorMessage = null;
    try {
      _myReports = await _repository.fetchMyReports(userId: userId);
    } catch (error) {
      _myReportsErrorMessage = _cleanError(error);
    } finally {
      _safeNotify();
    }
  }

  /// Mengatur filter tab status pada halaman Riwayat Laporan Saya.
  void setMyReportsStatusFilter(String? status) {
    _myReportsStatusFilter = status;
    _safeNotify();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
