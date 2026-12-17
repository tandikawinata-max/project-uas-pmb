import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/app_constants.dart';
import '../models/cv_analysis_result.dart';

/// Exception terstruktur untuk kegagalan pemindaian Computer Vision.
class RoadVisionException implements Exception {
  final String message;

  const RoadVisionException(this.message);

  @override
  String toString() => message;
}

/// Paket hasil lengkap dari Edge Function `analyze-road`, termasuk metadata
/// `confidence` dan `suggestedTitle` di samping [CvAnalysisResult].
class CvAnalysisDetail {
  final CvAnalysisResult result;
  final double confidence;
  final String suggestedTitle;
  final String description;

  const CvAnalysisDetail({
    required this.result,
    required this.confidence,
    required this.suggestedTitle,
    required this.description,
  });
}

/// Abstraksi repository Computer Vision untuk analisis foto infrastruktur jalan.
abstract class RoadVisionRepository {
  Future<CvAnalysisResult> analyzeRoadImage(File imageFile);

  Future<CvAnalysisDetail> analyzeRoadImageDetail(File imageFile) async {
    final result = await analyzeRoadImage(imageFile);
    return CvAnalysisDetail(
      result: result,
      confidence: 0.0,
      suggestedTitle: '',
      description: result.summary,
    );
  }
}

/// Implementasi pemanggilan Supabase Edge Function `analyze-road`.
class SupabaseRoadVisionRepository implements RoadVisionRepository {
  final SupabaseClient? _injectedClient;

  SupabaseRoadVisionRepository([this._injectedClient]);

  SupabaseClient get _client {
    if (_injectedClient != null) {
      return _injectedClient;
    }
    try {
      return Supabase.instance.client;
    } catch (_) {
      throw const RoadVisionException(
        'Layanan Supabase belum siap. Periksa konfigurasi .env atau isi laporan secara manual.',
      );
    }
  }

  @override
  Future<CvAnalysisResult> analyzeRoadImage(File imageFile) async {
    final detail = await analyzeRoadImageDetail(imageFile);
    return detail.result;
  }

  @override
  Future<CvAnalysisDetail> analyzeRoadImageDetail(File imageFile) async {
    if (!await imageFile.exists()) {
      throw const RoadVisionException(
        'File foto tidak ditemukan. Silakan pilih foto ulang.',
      );
    }

    try {
      final bytes = await imageFile.readAsBytes();
      if (bytes.isEmpty) {
        throw const RoadVisionException(
          'Ukuran file foto kosong. Silakan ambil foto lain.',
        );
      }

      final base64Image = base64Encode(bytes);
      final mimeType = _resolveMimeType(imageFile.path);

      final response = await _client.functions
          .invoke(
            AppConstants.analyzeRoadFunction,
            body: <String, dynamic>{
              'imageBase64': base64Image,
              'mimeType': mimeType,
            },
          )
          .timeout(const Duration(seconds: 30));

      final payload = _parseResponseData(response.data);
      final description = (payload['description'] ?? payload['summary'] ?? '')
          .toString()
          .trim();
      final suggestedTitle =
          (payload['suggested_title'] ?? '').toString().trim();
      final confidenceRaw = payload['confidence'];
      final double confidence = confidenceRaw is num
          ? confidenceRaw.toDouble().clamp(0.0, 1.0)
          : (double.tryParse('${confidenceRaw ?? ''}') ?? 0.0)
              .clamp(0.0, 1.0);

      final summaryText =
          description.isNotEmpty ? description : suggestedTitle;
      final cvResult = CvAnalysisResult.fromJson(<String, dynamic>{
        'category': payload['category'],
        'severity': payload['severity'],
        'summary': summaryText,
      });

      return CvAnalysisDetail(
        result: cvResult,
        confidence: confidence,
        suggestedTitle: suggestedTitle,
        description: description,
      );
    } on RoadVisionException {
      rethrow;
    } on TimeoutException {
      throw const RoadVisionException(
        'Analisis AI melebihi batas waktu. Periksa koneksi internet atau lanjutkan secara manual.',
      );
    } on SocketException {
      throw const RoadVisionException(
        'Tidak ada koneksi internet. Anda tetap dapat melanjutkan ke form laporan manual.',
      );
    } on FunctionException catch (error) {
      final serverMessage = _extractFunctionErrorMessage(
        error.details,
        error.reasonPhrase,
      );
      throw RoadVisionException(
        serverMessage ??
            'Gagal memanggil layanan AI (${error.status}). Anda dapat melanjutkan secara manual.',
      );
    } catch (_) {
      throw const RoadVisionException(
        'Terjadi kendala saat menganalisis foto. Silakan coba lagi atau lanjutkan secara manual.',
      );
    }
  }

  String _resolveMimeType(String filePath) {
    final ext = p.extension(filePath).toLowerCase();
    switch (ext) {
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }

  Map<String, dynamic> _parseResponseData(dynamic data) {
    if (data is Map<String, dynamic>) {
      return data;
    }
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    if (data is String && data.trim().isNotEmpty) {
      final decoded = jsonDecode(data);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    }
    throw const RoadVisionException(
      'Format respons analisis AI tidak dikenali.',
    );
  }

  String? _extractFunctionErrorMessage(
    dynamic details, [
    String? reasonPhrase,
  ]) {
    String? pickFromMap(Map<dynamic, dynamic> map) {
      final raw = map['error'] ?? map['message'] ?? map['msg'];
      if (raw == null) return null;
      final message = raw.toString().trim();
      return message.isNotEmpty ? message : null;
    }

    if (details is Map) {
      final message = pickFromMap(details);
      if (message != null) return message;
    }

    if (details is List<int> && details.isNotEmpty) {
      try {
        return _extractFunctionErrorMessage(utf8.decode(details), reasonPhrase);
      } catch (_) {
        // Abaikan bila bukan UTF-8 valid.
      }
    }

    if (details is String && details.trim().isNotEmpty) {
      final trimmed = details.trim();
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map) {
          final message = pickFromMap(decoded);
          if (message != null) return message;
        }
      } catch (_) {
        if (!trimmed.startsWith('<')) {
          return trimmed;
        }
      }
    }

    final reason = reasonPhrase?.trim();
    if (reason != null && reason.isNotEmpty) {
      return reason;
    }
    return null;
  }
}
