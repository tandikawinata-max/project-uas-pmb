import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/report.dart';

/// Repository untuk operasi laporan (`reports`) dan tindak lanjut (`report_followups`).
class ReportRepository {
  final SupabaseClient? client;

  ReportRepository({this.client});

  SupabaseClient get _supabase => client ?? Supabase.instance.client;

  /// Mengambil daftar laporan publik dengan opsi filter kategori, status,
  /// tingkat keparahan, dan pencarian kata kunci pada judul/deskripsi.
  Future<List<Report>> fetchReports({
    String? category,
    String? status,
    String? severity,
    String? query,
  }) async {
    try {
      var request = _supabase.from('reports').select();

      final trimmedCategory = category?.trim();
      if (trimmedCategory != null && trimmedCategory.isNotEmpty) {
        request = request.eq('category', trimmedCategory);
      }

      final trimmedStatus = status?.trim();
      if (trimmedStatus != null && trimmedStatus.isNotEmpty) {
        request = request.eq('status', trimmedStatus);
      }

      final trimmedSeverity = severity?.trim();
      if (trimmedSeverity != null && trimmedSeverity.isNotEmpty) {
        request = request.eq('severity', trimmedSeverity);
      }

      final trimmedQuery = query?.trim();
      if (trimmedQuery != null && trimmedQuery.isNotEmpty) {
        final safeQuery = trimmedQuery.replaceAll(',', ' ').replaceAll('%', '');
        if (safeQuery.isNotEmpty) {
          request = request.or(
            'title.ilike.%$safeQuery%,description.ilike.%$safeQuery%',
          );
        }
      }

      final response = await request.order('created_at', ascending: false);
      final rows = List<Map<String, dynamic>>.from(response as List);
      return rows.map(Report.fromJson).toList();
    } on PostgrestException {
      throw Exception('Gagal memuat data laporan dari server.');
    } catch (_) {
      throw Exception(
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      );
    }
  }

  /// Mengambil daftar laporan terbaru dari tabel `reports` terurut `created_at` menurun.
  Future<List<Report>> fetchLatestReports() {
    return fetchReports();
  }

  /// Mengambil daftar laporan khusus milik pengguna yang sedang login (`user_id`).
  Future<List<Report>> fetchMyReports({
    String? userId,
    String? status,
  }) async {
    try {
      final effectiveUserId = (userId != null && userId.trim().isNotEmpty)
          ? userId.trim()
          : _supabase.auth.currentUser?.id;

      if (effectiveUserId == null || effectiveUserId.isEmpty) {
        throw Exception(
          'Sesi pengguna tidak ditemukan. Silakan login terlebih dahulu.',
        );
      }

      var request = _supabase
          .from('reports')
          .select()
          .eq('user_id', effectiveUserId);

      final trimmedStatus = status?.trim();
      if (trimmedStatus != null && trimmedStatus.isNotEmpty) {
        request = request.eq('status', trimmedStatus);
      }

      final response = await request.order('created_at', ascending: false);
      final rows = List<Map<String, dynamic>>.from(response as List);
      return rows.map(Report.fromJson).toList();
    } on PostgrestException {
      throw Exception('Gagal memuat riwayat laporan Anda dari server.');
    } catch (error) {
      if (error is Exception &&
          error.toString().contains('Sesi pengguna tidak ditemukan')) {
        rethrow;
      }
      throw Exception(
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      );
    }
  }
}
