import 'dart:io';

import '../models/cv_analysis_result.dart';

/// Abstraksi repository Computer Vision untuk analisis foto infrastruktur jalan.
abstract class RoadVisionRepository {
  Future<CvAnalysisResult> analyzeRoadImage(File imageFile);
}

/// Implementasi pemanggilan Supabase Edge Function `analyze-road`.
class SupabaseRoadVisionRepository implements RoadVisionRepository {
  // TODO: Implementasi sesuai docs/TASKS.md

  @override
  Future<CvAnalysisResult> analyzeRoadImage(File imageFile) {
    throw UnimplementedError('analyzeRoadImage belum diimplementasikan');
  }
}
