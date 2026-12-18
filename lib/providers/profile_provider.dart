import 'package:flutter/foundation.dart';
import '../repositories/auth_repository.dart';
import '../repositories/offline_draft_repository.dart';
import '../repositories/profile_repository.dart';
import '../repositories/report_repository.dart';

class ProfileProvider extends ChangeNotifier {
  final ProfileRepository _profileRepository;
  final ReportRepository _reportRepository;
  final OfflineDraftRepository _offlineDraftRepository;

  ProfileProvider({
    ProfileRepository? profileRepository,
    ReportRepository? reportRepository,
    OfflineDraftRepository? offlineDraftRepository,
  }) : _profileRepository = profileRepository ?? ProfileRepository(),
       _reportRepository = reportRepository ?? ReportRepository(),
       _offlineDraftRepository =
           offlineDraftRepository ?? OfflineDraftRepository();

  bool _isLoading = false;
  bool _isUpdating = false;
  bool _isUploadingAvatar = false;
  String? _errorMessage;
  UserProfile? _profile;

  bool _isLoadingStats = false;
  bool _hasLoadedStats = false;
  int _statsRequestEpoch = 0;
  int _pelaporTotalReports = 0;
  int _pelaporDoneReports = 0;
  int _pelaporDraftCount = 0;
  int _petugasMenungguCount = 0;
  int _petugasDiprosesCount = 0;
  int _petugasSelesaiCount = 0;

  bool get isLoading => _isLoading;
  bool get isUpdating => _isUpdating;
  bool get isUploadingAvatar => _isUploadingAvatar;
  String? get errorMessage => _errorMessage;
  UserProfile? get profile => _profile;

  bool get isLoadingStats => _isLoadingStats;
  bool get hasLoadedStats => _hasLoadedStats;
  int get pelaporTotalReports => _pelaporTotalReports;
  int get pelaporDoneReports => _pelaporDoneReports;
  int get pelaporDraftCount => _pelaporDraftCount;
  int get petugasMenungguCount => _petugasMenungguCount;
  int get petugasDiprosesCount => _petugasDiprosesCount;
  int get petugasSelesaiCount => _petugasSelesaiCount;

  void setInitialProfile(UserProfile? userProfile) {
    if (_profile == null && userProfile != null) {
      _profile = userProfile;
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  void clearProfile() {
    _profile = null;
    _errorMessage = null;
    _isLoading = false;
    _isUpdating = false;
    _isUploadingAvatar = false;
    _isLoadingStats = false;
    _hasLoadedStats = false;
    _pelaporTotalReports = 0;
    _pelaporDoneReports = 0;
    _pelaporDraftCount = 0;
    _petugasMenungguCount = 0;
    _petugasDiprosesCount = 0;
    _petugasSelesaiCount = 0;
    notifyListeners();
  }

  Future<void> loadProfile({UserProfile? fallbackProfile}) async {
    if (fallbackProfile != null &&
        (_profile == null || _profile!.id != fallbackProfile.id)) {
      _profile = fallbackProfile;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetched = await _profileRepository.fetchCurrentProfile();
      _profile = fetched ?? _profile;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }

    final activeProfile = _profile ?? fallbackProfile;
    if (activeProfile != null) {
      final isPetugas = activeProfile.role.trim().toLowerCase() == 'petugas';
      await loadProfileStats(userId: activeProfile.id, isPetugas: isPetugas);
    }
  }

  /// Memuat angka statistik kartu profil sesuai peran (Pelapor vs Petugas).
  Future<void> loadProfileStats({
    String? userId,
    required bool isPetugas,
  }) async {
    final requestEpoch = ++_statsRequestEpoch;
    _isLoadingStats = true;
    notifyListeners();

    try {
      if (isPetugas) {
        try {
          final allReports = await _reportRepository.fetchReports();
          if (requestEpoch != _statsRequestEpoch) return;

          var menunggu = 0;
          var diproses = 0;
          var selesai = 0;
          for (final report in allReports) {
            switch (report.status.trim().toLowerCase()) {
              case 'menunggu':
                menunggu++;
                break;
              case 'diproses':
                diproses++;
                break;
              case 'selesai':
                selesai++;
                break;
            }
          }
          _petugasMenungguCount = menunggu;
          _petugasDiprosesCount = diproses;
          _petugasSelesaiCount = selesai;
        } catch (_) {
          // Pertahankan nilai aman tanpa mematahkan tampilan profil saat offline.
        }
      } else {
        final effectiveUserId = userId?.trim() ?? '';
        try {
          final myReports = await _reportRepository.fetchMyReports(
            userId: effectiveUserId.isNotEmpty ? effectiveUserId : null,
          );
          if (requestEpoch != _statsRequestEpoch) return;

          _pelaporTotalReports = myReports.length;
          _pelaporDoneReports = myReports
              .where(
                (report) => report.status.trim().toLowerCase() == 'selesai',
              )
              .length;
        } catch (_) {
          if (effectiveUserId.isNotEmpty) {
            try {
              final allReports = await _reportRepository.fetchReports();
              if (requestEpoch != _statsRequestEpoch) return;

              final owned = allReports
                  .where((report) => report.userId.trim() == effectiveUserId)
                  .toList();
              _pelaporTotalReports = owned.length;
              _pelaporDoneReports = owned
                  .where(
                    (report) => report.status.trim().toLowerCase() == 'selesai',
                  )
                  .length;
            } catch (_) {
              // Pertahankan nilai aman bila server tidak terjangkau.
            }
          }
        }

        try {
          final drafts = await _offlineDraftRepository.fetchDrafts();
          if (requestEpoch != _statsRequestEpoch) return;
          _pelaporDraftCount = drafts.length;
        } catch (_) {
          // Pertahankan nilai aman bila pembacaan SQLite gagal.
        }
      }
      if (requestEpoch == _statsRequestEpoch) {
        _hasLoadedStats = true;
      }
    } finally {
      if (requestEpoch == _statsRequestEpoch) {
        _isLoadingStats = false;
        notifyListeners();
      }
    }
  }

  Future<bool> updateProfile({
    required String fullName,
    required String phone,
  }) async {
    _isUpdating = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _profileRepository.updateCurrentProfile(
        fullName: fullName,
        phone: phone,
      );
      _profile = updated;
      _isUpdating = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _isUpdating = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> uploadAvatar(Uint8List bytes, String fileExt) async {
    _isUploadingAvatar = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _profileRepository.uploadAvatar(bytes, fileExt);
      return true;
    } catch (error) {
      _errorMessage = error.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isUploadingAvatar = false;
      notifyListeners();
    }
  }
}
