import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../core/utils/image_compressor.dart';
import '../models/cv_analysis_result.dart';
import '../repositories/road_vision_repository.dart';

/// Provider state pemindaian foto menggunakan Edge Function Computer Vision.
class CvScanProvider extends ChangeNotifier {
  final RoadVisionRepository? _injectedRepository;
  final ImagePicker _imagePicker;
  final Future<File> Function(File) _compressor;

  CvScanProvider({
    RoadVisionRepository? repository,
    ImagePicker? imagePicker,
    Future<File> Function(File)? compressor,
  })  : _injectedRepository = repository,
        _imagePicker = imagePicker ?? ImagePicker(),
        _compressor = compressor ?? ImageCompressor.compress;

  RoadVisionRepository get _repository =>
      _injectedRepository ?? SupabaseRoadVisionRepository();

  File? _selectedImage;
  File? _compressedImage;
  bool _isCompressing = false;
  bool _isAnalyzing = false;
  String? _errorMessage;
  CvAnalysisResult? _analysisResult;
  double? _confidence;
  String? _suggestedTitle;
  String? _description;

  File? get selectedImage => _selectedImage;
  File? get compressedImage => _compressedImage;
  File? get effectiveImage => _compressedImage ?? _selectedImage;
  bool get isCompressing => _isCompressing;
  bool get isAnalyzing => _isAnalyzing;
  bool get isBusy => _isCompressing || _isAnalyzing;
  String? get errorMessage => _errorMessage;
  CvAnalysisResult? get analysisResult => _analysisResult;
  double? get confidence => _confidence;
  String? get suggestedTitle => _suggestedTitle;
  String? get description => _description;
  bool get hasImage => _selectedImage != null;
  bool get hasResult => _analysisResult != null;

  /// Mengambil foto dari kamera atau galeri lalu langsung mengompresnya (< 1 MB).
  Future<void> pickImage(ImageSource source) async {
    if (isBusy) return;

    _errorMessage = null;

    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 90,
      );
      if (pickedFile == null) {
        return;
      }

      _selectedImage = File(pickedFile.path);
      _compressedImage = null;
      _analysisResult = null;
      _confidence = null;
      _suggestedTitle = null;
      _description = null;
      _isCompressing = true;
      notifyListeners();

      final compressed = await _compressor(_selectedImage!);
      _compressedImage = compressed;
    } catch (error) {
      _errorMessage =
          'Gagal menyiapkan foto: ${error.toString().replaceFirst('Exception: ', '')}';
    } finally {
      _isCompressing = false;
      notifyListeners();
    }
  }

  /// Mengirim foto terkompresi ke Edge Function `analyze-road` melalui [RoadVisionRepository].
  Future<bool> analyzeImage() async {
    final targetImage = effectiveImage;
    if (targetImage == null) {
      _errorMessage = 'Silakan pilih atau ambil foto terlebih dahulu.';
      notifyListeners();
      return false;
    }
    if (isBusy) return false;

    _isAnalyzing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final detail = await _repository.analyzeRoadImageDetail(targetImage);
      _analysisResult = detail.result;
      _confidence = detail.confidence;
      _suggestedTitle = detail.suggestedTitle;
      _description = detail.description;
      return true;
    } on RoadVisionException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage =
          'Gagal menganalisis foto. Anda tetap dapat melanjutkan ke form laporan secara manual.';
      return false;
    } finally {
      _isAnalyzing = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  void reset() {
    _selectedImage = null;
    _compressedImage = null;
    _isCompressing = false;
    _isAnalyzing = false;
    _errorMessage = null;
    _analysisResult = null;
    _confidence = null;
    _suggestedTitle = null;
    _description = null;
    notifyListeners();
  }
}
