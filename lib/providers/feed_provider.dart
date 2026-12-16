import 'package:flutter/foundation.dart';

import '../models/report.dart';
import '../repositories/report_repository.dart';

/// Provider state feed laporan terbaru, pencarian/filter, dan riwayat laporan saya.
class FeedProvider extends ChangeNotifier {
  final ReportRepository _repository;

  FeedProvider({ReportRepository? repository})
      : _repository = repository ?? ReportRepository();

  bool _isDisposed = false;

  // --- State Home Feed ---
  List<Report> _reports = [];
  bool _isLoading = false;
  String? _errorMessage;
  String? _selectedCategory;
  String? _selectedStatus;
  int _pendingReportsCount = 0;

  List<Report> get reports => List.unmodifiable(_reports);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get selectedCategory => _selectedCategory;
  String? get selectedStatus => _selectedStatus;
  int get pendingReportsCount => _pendingReportsCount;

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
  Future<void> loadLatestReports() async {
    if (_isLoading) return;

    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final fetched = await _repository.fetchReports(
        category: _selectedCategory,
        status: _selectedStatus,
      );
      _reports = fetched;
      if (_selectedCategory == null && _selectedStatus == null) {
        _pendingReportsCount =
            fetched.where((report) => report.status == 'Menunggu').length;
      }
    } catch (error) {
      _errorMessage = _cleanError(error);
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  /// Memuat ulang daftar laporan (pull-to-refresh).
  Future<void> refreshReports() async {
    _errorMessage = null;
    try {
      final fetched = await _repository.fetchReports(
        category: _selectedCategory,
        status: _selectedStatus,
      );
      _reports = fetched;
      if (_selectedCategory == null && _selectedStatus == null) {
        _pendingReportsCount =
            fetched.where((report) => report.status == 'Menunggu').length;
      }
    } catch (error) {
      _errorMessage = _cleanError(error);
    } finally {
      _safeNotify();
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
