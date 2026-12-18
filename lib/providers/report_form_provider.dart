import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/image_compressor.dart';
import '../core/utils/validators.dart';
import '../models/cv_analysis_result.dart';
import '../models/offline_draft.dart';
import '../models/report.dart';
import '../repositories/location_repository.dart';
import '../repositories/offline_draft_repository.dart';
import '../repositories/report_repository.dart';

/// Provider state form pelaporan, GPS otomatis, pengiriman cloud, dan simpan draft offline.
class ReportFormProvider extends ChangeNotifier {
  final LocationRepository _locationRepository;
  final ReportRepository _reportRepository;
  final OfflineDraftRepository _offlineDraftRepository;
  final ImagePicker _imagePicker;
  final Future<File> Function(File) _compressor;

  ReportFormProvider({
    LocationRepository? locationRepository,
    ReportRepository? reportRepository,
    OfflineDraftRepository? offlineDraftRepository,
    ImagePicker? imagePicker,
    Future<File> Function(File)? compressor,
  })  : _locationRepository = locationRepository ?? LocationRepository(),
        _reportRepository = reportRepository ?? ReportRepository(),
        _offlineDraftRepository =
            offlineDraftRepository ?? OfflineDraftRepository(),
        _imagePicker = imagePicker ?? ImagePicker(),
        _compressor = compressor ?? ImageCompressor.compress;

  File? _imageFile;
  CvAnalysisResult? _cvResult;
  String? _cvSuggestedCategory;
  double? _cvConfidence;
  String _selectedCategory = AppConstants.reportCategories.first;
  String _selectedSeverity = AppConstants.reportSeverities[1];

  double? _latitude;
  double? _longitude;
  double? _gpsAccuracyMeters;
  bool _isManualLocation = false;
  bool _isFetchingLocation = false;
  String? _locationErrorMessage;
  LocationFailureType? _locationFailureType;
  int _locationRequestEpoch = 0;

  bool _isPickingImage = false;
  bool _isSubmittingOnline = false;
  bool _isSavingDraft = false;
  String? _errorMessage;
  bool _isNetworkError = false;

  File? get imageFile => _imageFile;
  CvAnalysisResult? get cvResult => _cvResult;
  String? get cvSuggestedCategory => _cvSuggestedCategory;
  double? get cvConfidence => _cvConfidence;
  String get selectedCategory => _selectedCategory;
  String get selectedSeverity => _selectedSeverity;
  bool get hasCvSuggestion => _cvResult != null;
  bool get isCvCorrected =>
      _cvSuggestedCategory != null && _selectedCategory != _cvSuggestedCategory;

  double? get latitude => _latitude;
  double? get longitude => _longitude;
  double? get gpsAccuracyMeters => _gpsAccuracyMeters;
  bool get isManualLocation => _isManualLocation;
  bool get isFetchingLocation => _isFetchingLocation;
  String? get locationErrorMessage => _locationErrorMessage;
  LocationFailureType? get locationFailureType => _locationFailureType;
  bool get hasLocation => _latitude != null && _longitude != null;

  bool get isPickingImage => _isPickingImage;
  bool get isSubmittingOnline => _isSubmittingOnline;
  bool get isSavingDraft => _isSavingDraft;
  bool get isSubmitting => _isSubmittingOnline || _isSavingDraft;
  bool get isBusy => _isPickingImage || _isSubmittingOnline || _isSavingDraft;
  bool get hasImage => _imageFile != null;
  String? get errorMessage => _errorMessage;
  bool get isNetworkError => _isNetworkError;

  /// Menginisialisasi ulang state form dengan foto & hasil CV opsional.
  void initializeForm({
    File? imageFile,
    CvAnalysisResult? cvResult,
    double? confidence,
    bool autoFetchLocation = true,
  }) {
    _imageFile = imageFile;
    _cvResult = cvResult;
    _cvConfidence = confidence;

    if (cvResult != null &&
        AppConstants.reportCategories.contains(cvResult.category)) {
      _cvSuggestedCategory = cvResult.category;
      _selectedCategory = cvResult.category;
    } else {
      _cvSuggestedCategory = null;
      _selectedCategory = AppConstants.reportCategories.first;
    }

    if (cvResult != null &&
        AppConstants.reportSeverities.contains(cvResult.severity)) {
      _selectedSeverity = cvResult.severity;
    } else {
      _selectedSeverity = AppConstants.reportSeverities[1];
    }

    _latitude = null;
    _longitude = null;
    _gpsAccuracyMeters = null;
    _isManualLocation = false;
    _isFetchingLocation = false;
    _locationErrorMessage = null;
    _locationFailureType = null;
    _locationRequestEpoch++;

    _isPickingImage = false;
    _isSubmittingOnline = false;
    _isSavingDraft = false;
    _errorMessage = null;
    _isNetworkError = false;

    notifyListeners();

    if (autoFetchLocation) {
      fetchCurrentLocation();
    }
  }

  /// Memilih atau mengganti foto laporan langsung dari kamera atau galeri.
  Future<void> pickImage(ImageSource source) async {
    if (isBusy) return;

    _errorMessage = null;
    _isNetworkError = false;

    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 90,
      );
      if (picked == null) return;

      _isPickingImage = true;
      notifyListeners();

      final compressed = await _compressor(File(picked.path));
      _imageFile = compressed;
    } catch (error) {
      _errorMessage =
          'Gagal menyiapkan foto: ${error.toString().replaceFirst('Exception: ', '')}';
    } finally {
      _isPickingImage = false;
      notifyListeners();
    }
  }

  /// Mengubah kategori masalah yang dipilih pengguna (untuk koreksi manual).
  void setCategory(String category) {
    if (!AppConstants.reportCategories.contains(category)) return;
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    notifyListeners();
  }

  /// Mengubah tingkat keparahan yang dipilih pengguna.
  void setSeverity(String severity) {
    if (!AppConstants.reportSeverities.contains(severity)) return;
    if (_selectedSeverity == severity) return;
    _selectedSeverity = severity;
    notifyListeners();
  }

  /// Mengambil koordinat GPS terkini melalui [LocationRepository].
  Future<bool> fetchCurrentLocation() async {
    if (_isFetchingLocation) return false;

    final requestEpoch = ++_locationRequestEpoch;
    _isFetchingLocation = true;
    _locationErrorMessage = null;
    _locationFailureType = null;
    notifyListeners();

    try {
      final coords = await _locationRepository.getCurrentLocation();
      if (requestEpoch != _locationRequestEpoch) {
        return false;
      }
      _latitude = coords.latitude;
      _longitude = coords.longitude;
      _gpsAccuracyMeters = coords.accuracyMeters;
      _isManualLocation = false;
      return true;
    } on LocationException catch (error) {
      if (requestEpoch != _locationRequestEpoch) {
        return false;
      }
      _locationErrorMessage = error.message;
      _locationFailureType = error.type;
      return false;
    } catch (_) {
      if (requestEpoch != _locationRequestEpoch) {
        return false;
      }
      _locationErrorMessage =
          'Gagal mengambil koordinat GPS perangkat. Silakan coba lagi.';
      _locationFailureType = LocationFailureType.unknown;
      return false;
    } finally {
      if (requestEpoch == _locationRequestEpoch) {
        _isFetchingLocation = false;
        notifyListeners();
      }
    }
  }

  /// Mengatur koordinat lokasi secara manual dari pemilih pin di peta.
  void setManualLocation({
    required double latitude,
    required double longitude,
  }) {
    if (!latitude.isFinite ||
        !longitude.isFinite ||
        latitude < -90.0 ||
        latitude > 90.0 ||
        longitude < -180.0 ||
        longitude > 180.0) {
      return;
    }

    _locationRequestEpoch++;
    _latitude = latitude;
    _longitude = longitude;
    _gpsAccuracyMeters = null;
    _isManualLocation = true;
    _isFetchingLocation = false;
    _locationErrorMessage = null;
    _locationFailureType = null;
    notifyListeners();
  }

  /// Membuka pengaturan GPS atau izin aplikasi sesuai jenis kegagalan lokasi terakhir.
  Future<void> openLocationSettingsForFailure() async {
    if (_locationFailureType == LocationFailureType.serviceDisabled) {
      await _locationRepository.openLocationSettings();
    } else if (_locationFailureType ==
        LocationFailureType.permissionDeniedForever) {
      await _locationRepository.openAppSettings();
    }
  }

  /// Memvalidasi prasyarat domain sebelum pengiriman atau penyimpanan draft.
  String? validateBeforeSubmit({
    required String title,
    required String description,
  }) {
    if (_imageFile == null) {
      return 'Foto kerusakan wajib dipilih terlebih dahulu.';
    }
    final titleError = Validators.reportTitle(title);
    if (titleError != null) {
      return '$titleError.';
    }
    final descriptionError = Validators.reportDescription(description);
    if (descriptionError != null) {
      return '$descriptionError.';
    }
    if (!hasLocation) {
      return 'Koordinat GPS belum terkunci. Ambil lokasi GPS atau pilih titik di peta terlebih dahulu.';
    }
    return null;
  }

  /// Mengirim laporan ke Supabase Storage & tabel `reports`.
  Future<Report?> submitOnline({
    required String title,
    required String description,
    String? addressLabel,
  }) async {
    if (isBusy) return null;

    final validationError = validateBeforeSubmit(
      title: title,
      description: description,
    );
    if (validationError != null) {
      _errorMessage = validationError;
      _isNetworkError = false;
      notifyListeners();
      return null;
    }

    _isSubmittingOnline = true;
    _errorMessage = null;
    _isNetworkError = false;
    notifyListeners();

    try {
      final created = await _reportRepository.createReport(
        imageFile: _imageFile!,
        title: title,
        description: description,
        category: _selectedCategory,
        severity: _selectedSeverity,
        latitude: _latitude!,
        longitude: _longitude!,
        addressLabel: addressLabel,
        cvSuggestedCategory: _cvSuggestedCategory,
        isCvCorrected: isCvCorrected,
      );
      return created;
    } on ReportNetworkException catch (error) {
      _errorMessage = error.message;
      _isNetworkError = true;
      return null;
    } catch (error) {
      _errorMessage = error.toString().replaceFirst('Exception: ', '');
      _isNetworkError = false;
      return null;
    } finally {
      _isSubmittingOnline = false;
      notifyListeners();
    }
  }

  /// Menyimpan laporan sebagai draft lokal ke SQLite (`offline_drafts`).
  Future<bool> saveOfflineDraft({
    required String title,
    required String description,
    String? addressLabel,
  }) async {
    if (isBusy) return false;

    final validationError = validateBeforeSubmit(
      title: title,
      description: description,
    );
    if (validationError != null) {
      _errorMessage = validationError;
      _isNetworkError = false;
      notifyListeners();
      return false;
    }

    if (!await _imageFile!.exists()) {
      _errorMessage = 'File foto tidak ditemukan. Silakan pilih foto ulang.';
      _isNetworkError = false;
      notifyListeners();
      return false;
    }

    _isSavingDraft = true;
    _errorMessage = null;
    _isNetworkError = false;
    notifyListeners();

    try {
      final trimmedAddress = addressLabel?.trim();
      final draft = OfflineDraft(
        localImagePath: _imageFile!.path,
        title: title.trim(),
        description: description.trim(),
        category: _selectedCategory,
        severity: _selectedSeverity,
        latitude: _latitude!,
        longitude: _longitude!,
        addressLabel: (trimmedAddress != null && trimmedAddress.isNotEmpty)
            ? trimmedAddress
            : null,
        cvSuggestedCategory: _cvSuggestedCategory,
        isCvCorrected: isCvCorrected,
        syncStatus: 'pending',
        createdAt: DateTime.now(),
      );

      await _offlineDraftRepository.saveDraft(draft);
      return true;
    } catch (error) {
      _errorMessage = error.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isSavingDraft = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage == null && !_isNetworkError) return;
    _errorMessage = null;
    _isNetworkError = false;
    notifyListeners();
  }
}
