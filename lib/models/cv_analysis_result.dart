import 'report.dart';

/// Model hasil analisis Computer Vision dari Edge Function `analyze-road`.
class CvAnalysisResult {
  final String category;
  final String severity;
  final String summary;

  const CvAnalysisResult({
    required this.category,
    required this.severity,
    required this.summary,
  });

  factory CvAnalysisResult.fromJson(Map<String, dynamic> json) {
    final rawCategory = json['category']?.toString() ?? '';
    final rawSeverity = json['severity']?.toString() ?? '';

    return CvAnalysisResult(
      category: Report.allowedCategories.contains(rawCategory)
          ? rawCategory
          : 'road_damage',
      severity: Report.allowedSeverities.contains(rawSeverity)
          ? rawSeverity
          : 'Sedang',
      summary: json['summary']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'category': category,
      'severity': severity,
      'summary': summary,
    };
  }

  CvAnalysisResult copyWith({
    String? category,
    String? severity,
    String? summary,
  }) {
    return CvAnalysisResult(
      category: category ?? this.category,
      severity: severity ?? this.severity,
      summary: summary ?? this.summary,
    );
  }
}
