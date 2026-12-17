import 'report.dart';

/// Model ringkasan statistik laporan per kategori, tingkat keparahan, dan status.
class AreaSummary {
  final int totalReports;
  final Map<String, int> byCategory;
  final Map<String, int> bySeverity;
  final Map<String, int> byStatus;

  const AreaSummary({
    required this.totalReports,
    required this.byCategory,
    required this.bySeverity,
    required this.byStatus,
  });

  factory AreaSummary.empty() {
    return const AreaSummary(
      totalReports: 0,
      byCategory: {
        'road_damage': 0,
        'sidewalk_hazard': 0,
        'safety_facility': 0,
      },
      bySeverity: {
        'Ringan': 0,
        'Sedang': 0,
        'Bahaya': 0,
      },
      byStatus: {
        'Menunggu': 0,
        'Diproses': 0,
        'Selesai': 0,
      },
    );
  }

  factory AreaSummary.fromReports(List<Report> reports) {
    final categoryCounts = {
      for (final category in Report.allowedCategories) category: 0,
    };
    final severityCounts = {
      for (final severity in Report.allowedSeverities) severity: 0,
    };
    final statusCounts = {
      for (final status in Report.allowedStatuses) status: 0,
    };

    final categoryLookup = {
      for (final category in Report.allowedCategories)
        category.toLowerCase(): category,
    };
    final severityLookup = {
      for (final severity in Report.allowedSeverities)
        severity.toLowerCase(): severity,
    };
    final statusLookup = {
      for (final status in Report.allowedStatuses) status.toLowerCase(): status,
    };

    for (final report in reports) {
      final canonicalCategory =
          categoryLookup[report.category.trim().toLowerCase()];
      if (canonicalCategory != null) {
        categoryCounts[canonicalCategory] =
            categoryCounts[canonicalCategory]! + 1;
      }

      final canonicalSeverity =
          severityLookup[report.severity.trim().toLowerCase()];
      if (canonicalSeverity != null) {
        severityCounts[canonicalSeverity] =
            severityCounts[canonicalSeverity]! + 1;
      }

      final canonicalStatus = statusLookup[report.status.trim().toLowerCase()];
      if (canonicalStatus != null) {
        statusCounts[canonicalStatus] = statusCounts[canonicalStatus]! + 1;
      }
    }

    return AreaSummary(
      totalReports: reports.length,
      byCategory: categoryCounts,
      bySeverity: severityCounts,
      byStatus: statusCounts,
    );
  }

  bool get isEmpty => totalReports == 0;

  int countForCategory(String category) => byCategory[category] ?? 0;

  int countForSeverity(String severity) => bySeverity[severity] ?? 0;

  int countForStatus(String status) => byStatus[status] ?? 0;

  double ratioOf(int count) {
    if (totalReports <= 0) return 0.0;
    return (count / totalReports).clamp(0.0, 1.0);
  }

  factory AreaSummary.fromJson(Map<String, dynamic> json) {
    Map<String, int> parseIntMap(dynamic raw, List<String> keys) {
      final result = {for (final key in keys) key: 0};
      if (raw is Map) {
        for (final key in keys) {
          final value = raw[key];
          if (value is num) {
            result[key] = value.toInt();
          } else if (value != null) {
            result[key] = int.tryParse(value.toString()) ?? 0;
          }
        }
      }
      return result;
    }

    return AreaSummary(
      totalReports: (json['total_reports'] as num?)?.toInt() ?? 0,
      byCategory: parseIntMap(json['by_category'], Report.allowedCategories),
      bySeverity: parseIntMap(json['by_severity'], Report.allowedSeverities),
      byStatus: parseIntMap(json['by_status'], Report.allowedStatuses),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total_reports': totalReports,
      'by_category': byCategory,
      'by_severity': bySeverity,
      'by_status': byStatus,
    };
  }
}
