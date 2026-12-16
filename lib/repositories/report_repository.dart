import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/image_compressor.dart';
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

  /// Mengirim tindak lanjut petugas: kompresi & unggah foto bukti ke `report-images/proofs/`,
  /// menyisipkan record ke `report_followups`, dan memperbarui status di `reports`.
  Future<void> submitFollowup({
    required String reportId,
    required String newStatus,
    required String notes,
    File? proofImageFile,
  }) async {
    final trimmedReportId = reportId.trim();
    final trimmedStatus = newStatus.trim();
    final trimmedNotes = notes.trim();

    if (trimmedReportId.isEmpty) {
      throw Exception('ID laporan tidak valid.');
    }
    if (!AppConstants.reportStatuses.contains(trimmedStatus)) {
      throw Exception('Status laporan tidak valid.');
    }
    if (trimmedNotes.isEmpty) {
      throw Exception('Catatan tindak lanjut wajib diisi.');
    }
    if (trimmedStatus == 'Selesai' && proofImageFile == null) {
      throw Exception(
        'Foto bukti perbaikan wajib dipilih untuk status Selesai.',
      );
    }

    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('Sesi pengguna berakhir. Silakan login kembali.');
    }

    final role = await fetchCurrentUserRole();
    if ((role ?? '').trim().toLowerCase() != 'petugas') {
      throw Exception(
        'Akses ditolak. Hanya akun Petugas yang dapat menindaklanjuti laporan.',
      );
    }

    try {
      String? proofImageUrl;
      if (proofImageFile != null) {
        final compressedFile = await _compressProofImage(proofImageFile);
        proofImageUrl = await _uploadProofImage(
          reportId: trimmedReportId,
          file: compressedFile,
        );
      }

      final followupPayload = <String, dynamic>{
        'report_id': trimmedReportId,
        'officer_id': user.id,
        'status_after': trimmedStatus,
        'notes': trimmedNotes,
        if (proofImageUrl != null && proofImageUrl.isNotEmpty)
          'proof_image_url': proofImageUrl,
      };

      await _insertFollowupRecord(followupPayload);

      final reportUpdatePayload = <String, dynamic>{
        'status': trimmedStatus,
        if (proofImageUrl != null && proofImageUrl.isNotEmpty)
          'proof_image_url': proofImageUrl,
      };

      await _client
          .from('reports')
          .update(reportUpdatePayload)
          .eq('id', trimmedReportId);
    } on StorageException catch (error) {
      throw Exception('Gagal mengunggah foto bukti: ${error.message}');
    } on PostgrestException catch (error) {
      throw Exception('Gagal menyimpan tindak lanjut: ${error.message}');
    } catch (error) {
      if (error is Exception) {
        rethrow;
      }
      throw Exception('Terjadi kesalahan saat menyimpan tindak lanjut: $error');
    }
  }

  Future<void> _insertFollowupRecord(Map<String, dynamic> payload) async {
    try {
      await _client.from('report_followups').insert(payload);
    } on PostgrestException catch (error) {
      final mentionsProofColumn = error.message
          .toLowerCase()
          .contains('proof_image_url');
      if (payload.containsKey('proof_image_url') && mentionsProofColumn) {
        final fallbackPayload = Map<String, dynamic>.from(payload)
          ..remove('proof_image_url');
        await _client.from('report_followups').insert(fallbackPayload);
        return;
      }
      rethrow;
    }
  }

  Future<File> _compressProofImage(File sourceFile) async {
    final helperFile = await ImageCompressor.compress(sourceFile);
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final targetPath = p.join(
      Directory.systemTemp.path,
      'cekjalan_proof_$timestamp.jpg',
    );

    try {
      final firstPass = await FlutterImageCompress.compressAndGetFile(
        helperFile.path,
        targetPath,
        minWidth: 1280,
        minHeight: 1280,
        quality: 75,
        format: CompressFormat.jpeg,
      );

      if (firstPass == null) {
        return helperFile;
      }

      var resultFile = File(firstPass.path);
      if (await resultFile.length() > 1024 * 1024) {
        final secondTargetPath = p.join(
          Directory.systemTemp.path,
          'cekjalan_proof_${timestamp}_q55.jpg',
        );
        final secondPass = await FlutterImageCompress.compressAndGetFile(
          resultFile.path,
          secondTargetPath,
          minWidth: 1024,
          minHeight: 1024,
          quality: 55,
          format: CompressFormat.jpeg,
        );
        if (secondPass != null) {
          resultFile = File(secondPass.path);
        }
      }
      return resultFile;
    } catch (_) {
      return helperFile;
    }
  }

  Future<String> _uploadProofImage({
    required String reportId,
    required File file,
  }) async {
    final ext = p.extension(file.path).toLowerCase();
    final isPng = ext == '.png';
    final fileExt = isPng ? '.png' : '.jpg';
    final contentType = isPng ? 'image/png' : 'image/jpeg';
    final storagePath =
        'proofs/${reportId}_${DateTime.now().millisecondsSinceEpoch}$fileExt';

    await _client.storage.from(AppConstants.reportImagesBucket).upload(
          storagePath,
          file,
          fileOptions: FileOptions(
            contentType: contentType,
            upsert: false,
          ),
        );

    return _client.storage
        .from(AppConstants.reportImagesBucket)
        .getPublicUrl(storagePath);
  }
}
