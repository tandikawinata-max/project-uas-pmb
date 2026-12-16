import 'package:flutter/foundation.dart';

import '../models/report.dart';
import '../models/report_followup.dart';
import '../repositories/report_repository.dart';

/// Provider state detail laporan dan riwayat catatan tindak lanjut.
class ReportDetailProvider extends ChangeNotifier {
  final ReportRepository _repository;

  ReportDetailProvider({ReportRepository? repository})
      : _repository = repository ?? ReportRepository();

  bool _isLoading = false;
  String? _errorMessage;
  Report? _report;
  List<ReportFollowup> _followups = const <ReportFollowup>[];
  bool _isPetugas = false;
  String? _currentReportId;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Report? get report => _report;
  List<ReportFollowup> get followups => _followups;
  bool get isPetugas => _isPetugas;
  String? get currentReportId => _currentReportId;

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
      _errorMessage = null;
      _isLoading = false;
      notifyListeners();
      return;
    }

    if (!isRefresh || _currentReportId != trimmedId) {
      _report = null;
      _followups = const <ReportFollowup>[];
      _isPetugas = false;
    }

    _currentReportId = trimmedId;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final reportFuture = _repository.fetchReportById(trimmedId);
      final followupsFuture = _repository.fetchReportFollowups(trimmedId);
      final roleFuture = _repository.fetchCurrentUserRole();

      final reportResult = await reportFuture;
      if (reportResult == null) {
        _report = null;
        _followups = const <ReportFollowup>[];
        _isPetugas = false;
        return;
      }

      final followupsResult = await followupsFuture;
      final roleResult = await roleFuture;

      _report = reportResult;
      _followups = followupsResult;
      _isPetugas = (roleResult ?? '').trim().toLowerCase() == 'petugas';
    } catch (error) {
      _errorMessage = _cleanErrorMessage(error);
    } finally {
      _isLoading = false;
      notifyListeners();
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
    _currentReportId = null;
    notifyListeners();
  }

  String _cleanErrorMessage(Object error) {
    final raw = error.toString().trim();
    if (raw.startsWith('Exception: ')) {
      return raw.substring('Exception: '.length);
    }
    return raw.isEmpty ? 'Gagal memuat detail laporan.' : raw;
  }
}
