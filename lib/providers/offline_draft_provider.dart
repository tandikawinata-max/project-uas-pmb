import 'package:flutter/foundation.dart';

import '../models/offline_draft.dart';
import '../repositories/offline_draft_repository.dart';
import '../repositories/report_repository.dart';

/// Provider state manajemen dan sinkronisasi draft laporan offline SQLite.
class OfflineDraftProvider extends ChangeNotifier {
  final OfflineDraftRepository _draftRepository;
  final ReportRepository _reportRepository;

  OfflineDraftProvider({
    OfflineDraftRepository? draftRepository,
    ReportRepository? reportRepository,
  })  : _draftRepository = draftRepository ?? OfflineDraftRepository(),
        _reportRepository = reportRepository ?? ReportRepository();

  bool _isLoading = false;
  bool _isSyncingAll = false;
  final Set<int> _syncingDraftIds = <int>{};
  final Set<int> _deletingDraftIds = <int>{};
  String? _errorMessage;
  List<OfflineDraft> _drafts = const <OfflineDraft>[];

  bool get isLoading => _isLoading;
  bool get isSyncingAll => _isSyncingAll;
  String? get errorMessage => _errorMessage;
  List<OfflineDraft> get drafts => _drafts;

  bool isDraftSyncing(int? draftId) =>
      draftId != null && _syncingDraftIds.contains(draftId);

  bool isDraftDeleting(int? draftId) =>
      draftId != null && _deletingDraftIds.contains(draftId);

  bool get isBusy =>
      _isLoading ||
      _isSyncingAll ||
      _syncingDraftIds.isNotEmpty ||
      _deletingDraftIds.isNotEmpty;

  /// Memuat seluruh draf laporan dari SQLite lokal.
  Future<void> loadDrafts() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _drafts = await _draftRepository.fetchDrafts();
    } catch (error) {
      _errorMessage = _cleanErrorMessage(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mengirim satu draf ke Supabase Storage & tabel `reports`, lalu menghapusnya dari SQLite jika sukses.
  /// Mengembalikan `null` jika berhasil, atau pesan error jika gagal (draf lokal tetap dipertahankan).
  Future<String?> syncDraft(OfflineDraft draft) async {
    final draftId = draft.id;
    if (draftId == null) {
      return 'ID draf lokal tidak valid.';
    }
    if (_syncingDraftIds.contains(draftId) ||
        _deletingDraftIds.contains(draftId)) {
      return null;
    }

    _syncingDraftIds.add(draftId);
    notifyListeners();

    try {
      await _reportRepository.submitOfflineDraft(draft);
      await _draftRepository.deleteDraft(draftId);
      _drafts = _drafts.where((item) => item.id != draftId).toList();
      return null;
    } catch (error) {
      final message = _cleanErrorMessage(error);
      await _persistFailedStatus(draftId, message);
      return message;
    } finally {
      _syncingDraftIds.remove(draftId);
      notifyListeners();
    }
  }

  /// Mengirim seluruh draf yang tersimpan secara berurutan.
  Future<({int sent, int failed})> syncAllDrafts() async {
    if (_isSyncingAll || _drafts.isEmpty) {
      return (sent: 0, failed: 0);
    }

    _isSyncingAll = true;
    notifyListeners();

    var sentCount = 0;
    var failedCount = 0;

    try {
      final snapshot = List<OfflineDraft>.from(_drafts);
      for (final draft in snapshot) {
        final error = await syncDraft(draft);
        if (error == null) {
          sentCount++;
        } else {
          failedCount++;
        }
      }
      return (sent: sentCount, failed: failedCount);
    } finally {
      _isSyncingAll = false;
      notifyListeners();
    }
  }

  /// Menghapus satu draf dari SQLite lokal.
  Future<String?> deleteDraft(OfflineDraft draft) async {
    final draftId = draft.id;
    if (draftId == null) {
      return 'ID draf lokal tidak valid.';
    }
    if (_syncingDraftIds.contains(draftId) ||
        _deletingDraftIds.contains(draftId)) {
      return null;
    }

    _deletingDraftIds.add(draftId);
    notifyListeners();

    try {
      await _draftRepository.deleteDraft(draftId);
      _drafts = _drafts.where((item) => item.id != draftId).toList();
      return null;
    } catch (error) {
      return _cleanErrorMessage(error);
    } finally {
      _deletingDraftIds.remove(draftId);
      notifyListeners();
    }
  }

  Future<void> _persistFailedStatus(int draftId, String message) async {
    try {
      await _draftRepository.markDraftFailed(draftId, message);
    } catch (_) {
      // Tetap perbarui state in-memory meski pembaruan status lokal gagal.
    }

    _drafts = _drafts
        .map(
          (item) => item.id == draftId
              ? item.copyWith(syncStatus: 'failed', errorMessage: message)
              : item,
        )
        .toList();
  }

  String _cleanErrorMessage(Object error) {
    final raw = error.toString().trim();
    if (raw.startsWith('Exception: ')) {
      return raw.substring('Exception: '.length);
    }
    return raw.isEmpty ? 'Terjadi kesalahan saat memproses draf.' : raw;
  }
}
