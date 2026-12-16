import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/constants/app_constants.dart';
import '../models/report.dart';
import '../repositories/report_repository.dart';

/// Provider state tindak lanjut laporan oleh petugas dan unggah foto bukti.
class FollowupProvider extends ChangeNotifier {
  static const int minNotesLength = 10;

  final ReportRepository _repository;

  FollowupProvider({ReportRepository? repository})
      : _repository = repository ?? ReportRepository();

  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _submitErrorMessage;
  Report? _report;
  bool _isPetugas = false;
  String _selectedStatus = AppConstants.reportStatuses.first;
  File? _selectedProofFile;
  String? _currentReportId;

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String? get submitErrorMessage => _submitErrorMessage;
  Report? get report => _report;
  bool get isPetugas => _isPetugas;
  String get selectedStatus => _selectedStatus;
  File? get selectedProofFile => _selectedProofFile;
  String? get currentReportId => _currentReportId;

  /// Memuat data laporan dan memverifikasi peran Petugas untuk [reportId].
  Future<void> initialize(String reportId) async {
    final trimmedId = reportId.trim();
    if (trimmedId.isEmpty) {
      _currentReportId = null;
      _report = null;
      _isPetugas = false;
      _selectedProofFile = null;
      _errorMessage = null;
      _submitErrorMessage = null;
      _isLoading = false;
      notifyListeners();
      return;
    }

    _currentReportId = trimmedId;
    _isLoading = true;
    _errorMessage = null;
    _submitErrorMessage = null;
    _report = null;
    _isPetugas = false;
    _selectedProofFile = null;
    notifyListeners();

    try {
      final reportFuture = _repository.fetchReportById(trimmedId);
      final roleFuture = _repository.fetchCurrentUserRole();

      final reportResult = await reportFuture;
      final roleResult = await roleFuture;

      _report = reportResult;
      _isPetugas = (roleResult ?? '').trim().toLowerCase() == 'petugas';

      if (reportResult != null &&
          AppConstants.reportStatuses.contains(reportResult.status)) {
        _selectedStatus = reportResult.status;
      } else {
        _selectedStatus = AppConstants.reportStatuses.first;
      }
    } catch (error) {
      _errorMessage = _cleanErrorMessage(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Memilih status tindak lanjut baru.
  void setSelectedStatus(String status) {
    if (!AppConstants.reportStatuses.contains(status)) {
      return;
    }
    _selectedStatus = status;
    _submitErrorMessage = null;
    notifyListeners();
  }

  /// Menetapkan atau menghapus file foto bukti perbaikan.
  void setProofImage(File? file) {
    _selectedProofFile = file;
    _submitErrorMessage = null;
    notifyListeners();
  }

  /// Menghapus pesan error submit terakhir.
  void clearSubmitError() {
    if (_submitErrorMessage == null) {
      return;
    }
    _submitErrorMessage = null;
    notifyListeners();
  }

  /// Memvalidasi dan mengirim tindak lanjut ke Supabase melalui [ReportRepository].
  Future<bool> submitFollowup({
    required String reportId,
    required String notes,
  }) async {
    final trimmedId = reportId.trim();
    final trimmedNotes = notes.trim();

    if (!_isPetugas) {
      _submitErrorMessage =
          'Akses ditolak. Hanya pengguna dengan peran Petugas yang dapat menyimpan tindak lanjut.';
      notifyListeners();
      return false;
    }

    if (trimmedId.isEmpty) {
      _submitErrorMessage = 'ID laporan tidak valid.';
      notifyListeners();
      return false;
    }

    if (trimmedNotes.isEmpty) {
      _submitErrorMessage = 'Catatan tindak lanjut wajib diisi.';
      notifyListeners();
      return false;
    }

    if (trimmedNotes.length < minNotesLength) {
      _submitErrorMessage =
          'Catatan tindak lanjut minimal $minNotesLength karakter.';
      notifyListeners();
      return false;
    }

    if (_selectedStatus == 'Selesai' && _selectedProofFile == null) {
      _submitErrorMessage =
          'Foto bukti perbaikan wajib dipilih apabila status diubah ke Selesai.';
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    _submitErrorMessage = null;
    notifyListeners();

    try {
      await _repository.submitFollowup(
        reportId: trimmedId,
        newStatus: _selectedStatus,
        notes: trimmedNotes,
        proofImageFile: _selectedProofFile,
      );
      return true;
    } catch (error) {
      _submitErrorMessage = _cleanErrorMessage(error);
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  String _cleanErrorMessage(Object error) {
    final raw = error.toString().trim();
    if (raw.startsWith('Exception: ')) {
      return raw.substring('Exception: '.length);
    }
    return raw.isEmpty ? 'Gagal memproses tindak lanjut.' : raw;
  }
}
