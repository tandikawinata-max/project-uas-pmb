import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/report.dart';
import '../models/report_followup.dart';

/// Repository untuk operasi laporan (`reports`) dan tindak lanjut (`report_followups`).
class ReportRepository {
  final SupabaseClient? _injectedClient;

  ReportRepository({SupabaseClient? client}) : _injectedClient = client;

  SupabaseClient get _client => _injectedClient ?? Supabase.instance.client;

  /// Mengambil detail satu laporan berdasarkan [reportId] dari tabel `reports`.
  Future<Report?> fetchReportById(String reportId) async {
    final trimmedId = reportId.trim();
    if (trimmedId.isEmpty) {
      return null;
    }

    try {
      final response = await _client
          .from('reports')
          .select()
          .eq('id', trimmedId)
          .maybeSingle();

      if (response == null) {
        return null;
      }
      return Report.fromJson(Map<String, dynamic>.from(response));
    } on PostgrestException catch (error) {
      throw Exception('Gagal memuat detail laporan: ${error.message}');
    } catch (error) {
      throw Exception('Terjadi kesalahan saat memuat detail laporan: $error');
    }
  }

  /// Mengambil daftar riwayat tindak lanjut untuk [reportId] dari tabel `report_followups`.
  Future<List<ReportFollowup>> fetchReportFollowups(String reportId) async {
    final trimmedId = reportId.trim();
    if (trimmedId.isEmpty) {
      return const <ReportFollowup>[];
    }

    try {
      final response = await _client
          .from('report_followups')
          .select()
          .eq('report_id', trimmedId)
          .order('created_at', ascending: false);

      return (response as List<dynamic>).map((item) {
        final raw = Map<String, dynamic>.from(item as Map);
        final normalized = <String, dynamic>{
          ...raw,
          'petugas_id': raw['officer_id'] ?? raw['petugas_id'] ?? '',
          'previous_status':
              raw['previous_status'] ?? raw['status_before'] ?? '',
          'new_status':
              raw['status_after'] ?? raw['new_status'] ?? raw['status_to'] ?? 'Diproses',
          'note': raw['notes'] ?? raw['note'] ?? '',
        };
        return ReportFollowup.fromJson(normalized);
      }).toList();
    } on PostgrestException catch (error) {
      throw Exception('Gagal memuat riwayat tindak lanjut: ${error.message}');
    } catch (error) {
      throw Exception(
        'Terjadi kesalahan saat memuat riwayat tindak lanjut: $error',
      );
    }
  }

  /// Mengambil peran (`role`) pengguna yang sedang login dari tabel `profiles`.
  Future<String?> fetchCurrentUserRole() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) {
        return null;
      }

      final response = await _client
          .from('profiles')
          .select('role')
          .eq('id', user.id)
          .maybeSingle();

      return response?['role']?.toString().trim();
    } catch (_) {
      return null;
    }
  }
}
