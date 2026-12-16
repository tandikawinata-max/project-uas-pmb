/// Konstanta domain terkunci dan konfigurasi statis aplikasi CekJalan.
abstract final class AppConstants {
  static const String appName = 'CekJalan';
  static const String reportImagesBucket = 'report-images';
  static const String analyzeRoadFunction = 'analyze-road';

  /// 3 kategori masalah wajib (nilai tetap).
  static const List<String> reportCategories = [
    'road_damage',
    'sidewalk_hazard',
    'safety_facility',
  ];

  /// Tingkat keparahan wajib.
  static const List<String> reportSeverities = [
    'Ringan',
    'Sedang',
    'Bahaya',
  ];

  /// Siklus status laporan wajib.
  static const List<String> reportStatuses = [
    'Menunggu',
    'Diproses',
    'Selesai',
  ];

  /// Peran pengguna resmi.
  static const List<String> userRoles = [
    'Pelapor',
    'Petugas',
  ];
}
