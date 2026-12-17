import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/image_compressor.dart';
import '../models/area_summary.dart';
import '../models/offline_draft.dart';
import '../models/report.dart';
import '../models/report_followup.dart';

typedef _JsonMap = Map<String, dynamic>;

/// Informasi ringkas pelapor non-sensitif untuk membantu verifikasi oleh Petugas.
class ReporterSummary {
  final String id;
  final String displayName;
  final String role;
  final DateTime? registeredAt;

  const ReporterSummary({
    required this.id,
    required this.displayName,
    required this.role,
    this.registeredAt,
  });
}

/// Exception khusus saat pengiriman laporan gagal karena perangkat offline / gangguan jaringan.
class ReportNetworkException implements Exception {
  final String message;

  const ReportNetworkException(this.message);

  @override
  String toString() => message;
}

/// Repository untuk operasi laporan (`reports`) dan tindak lanjut (`report_followups`).
class ReportRepository {
  final SupabaseClient? client;

  ReportRepository({this.client});

  SupabaseClient get _client => client ?? Supabase.instance.client;

  /// Mengambil daftar laporan publik dengan opsi filter kategori, status,
  /// tingkat keparahan, dan pencarian kata kunci pada judul/deskripsi.
  Future<List<Report>> fetchReports({
    String? category,
    String? status,
    String? severity,
    String? query,
  }) async {
    try {
      var request = _client.from('reports').select();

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
      return (response as List<dynamic>).map((item) {
        final raw = Map<String, dynamic>.from(item as Map);
        final normalized = <String, dynamic>{
          ...raw,
          'user_id': raw['user_id'] ?? raw['reporter_id'] ?? '',
        };
        return Report.fromJson(normalized);
      }).toList();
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

  /// Mengambil seluruh daftar laporan untuk kebutuhan peta radar (`MapRadarScreen`)
  /// dan fitur spasial lainnya tanpa mengubah perilaku method eksisting.
  Future<List<Report>> fetchMapReports({
    String? category,
    String? status,
    String? severity,
  }) {
    return fetchReports(
      category: category,
      status: status,
      severity: severity,
    );
  }

  /// Mengambil dan mengagregasi statistik laporan (`AreaSummary`) berdasarkan
  /// 3 kategori terkunci, 3 tingkat keparahan, dan 3 status penyelesaian.
  Future<AreaSummary> fetchAreaSummary({
    String? category,
    String? status,
    String? severity,
  }) async {
    final reports = await fetchReports(
      category: category,
      status: status,
      severity: severity,
    );
    return AreaSummary.fromReports(reports);
  }

  /// Mengambil daftar laporan khusus milik pengguna yang sedang login (`user_id`).
  Future<List<Report>> fetchMyReports({String? userId, String? status}) async {
    try {
      final effectiveUserId = (userId != null && userId.trim().isNotEmpty)
          ? userId.trim()
          : _client.auth.currentUser?.id;

      if (effectiveUserId == null || effectiveUserId.isEmpty) {
        throw Exception(
          'Sesi pengguna tidak ditemukan. Silakan login terlebih dahulu.',
        );
      }

      List<dynamic> response;
      try {
        response = await _queryMyReportsByColumn(
          columnName: 'user_id',
          userId: effectiveUserId,
          status: status,
        );
        if (response.isEmpty) {
          try {
            final fallbackResponse = await _queryMyReportsByColumn(
              columnName: 'reporter_id',
              userId: effectiveUserId,
              status: status,
            );
            if (fallbackResponse.isNotEmpty) {
              response = fallbackResponse;
            }
          } on PostgrestException {
            // Abaikan bila skema hanya memakai kolom `user_id`.
          }
        }
      } on PostgrestException catch (error) {
        if (!error.message.toLowerCase().contains('user_id')) {
          rethrow;
        }
        response = await _queryMyReportsByColumn(
          columnName: 'reporter_id',
          userId: effectiveUserId,
          status: status,
        );
      }

      return response.map((item) {
        final raw = Map<String, dynamic>.from(item as Map);
        final normalized = <String, dynamic>{
          ...raw,
          'user_id': raw['user_id'] ?? raw['reporter_id'] ?? '',
        };
        return Report.fromJson(normalized);
      }).toList();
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

  Future<List<dynamic>> _queryMyReportsByColumn({
    required String columnName,
    required String userId,
    String? status,
  }) async {
    var request = _client.from('reports').select().eq(columnName, userId);

    final trimmedStatus = status?.trim();
    if (trimmedStatus != null && trimmedStatus.isNotEmpty) {
      request = request.eq('status', trimmedStatus);
    }

    final response = await request.order('created_at', ascending: false);
    return response as List<dynamic>;
  }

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
      final raw = Map<String, dynamic>.from(response);
      final normalized = <String, dynamic>{
        ...raw,
        'user_id': raw['user_id'] ?? raw['reporter_id'] ?? '',
      };
      return Report.fromJson(normalized);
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
              raw['status_after'] ??
              raw['new_status'] ??
              raw['status_to'] ??
              'Diproses',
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

  /// Mengambil identitas ringkas pelapor (hanya field non-sensitif) dari tabel `profiles`.
  /// Mengembalikan `null` secara aman apabila profil tidak ditemukan atau kolom terbatas.
  Future<ReporterSummary?> fetchReporterSummary(String reporterId) async {
    final trimmedId = reporterId.trim();
    if (trimmedId.isEmpty) {
      return null;
    }

    Map<String, dynamic>? rawProfile;
    try {
      final response = await _client
          .from('profiles')
          .select('id, full_name, role, created_at')
          .eq('id', trimmedId)
          .maybeSingle();
      if (response != null) {
        rawProfile = Map<String, dynamic>.from(response);
      }
    } on PostgrestException {
      try {
        final fallbackResponse = await _client
            .from('profiles')
            .select()
            .eq('id', trimmedId)
            .maybeSingle();
        if (fallbackResponse != null) {
          rawProfile = Map<String, dynamic>.from(fallbackResponse);
        }
      } catch (_) {
        return null;
      }
    } catch (_) {
      return null;
    }

    if (rawProfile == null) {
      return null;
    }

    final rawName =
        (rawProfile['full_name'] ?? rawProfile['name'] ?? '').toString().trim();
    final rawRole = (rawProfile['role'] ?? 'Pelapor').toString().trim();
    final normalizedRole = rawRole.isEmpty
        ? 'Pelapor'
        : '${rawRole[0].toUpperCase()}${rawRole.substring(1)}';
    final registeredAt = rawProfile['created_at'] != null
        ? DateTime.tryParse(rawProfile['created_at'].toString())
        : null;

    return ReporterSummary(
      id: (rawProfile['id'] ?? trimmedId).toString(),
      displayName: rawName.isNotEmpty ? rawName : 'Pelapor Terdaftar',
      role: normalizedRole,
      registeredAt: registeredAt,
    );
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
      final mentionsProofColumn = error.message.toLowerCase().contains(
        'proof_image_url',
      );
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

    await _client.storage
        .from(AppConstants.reportImagesBucket)
        .upload(
          storagePath,
          file,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        );

    return _client.storage
        .from(AppConstants.reportImagesBucket)
        .getPublicUrl(storagePath);
  }

  /// Mengompresi & mengunggah foto laporan ke `report-images/issues/`,
  /// lalu menyisipkan laporan baru ke tabel `reports` dengan status awal `Menunggu`.
  Future<Report> createReport({
    required File imageFile,
    required String title,
    required String description,
    required String category,
    required String severity,
    required double latitude,
    required double longitude,
    String? addressLabel,
    String? cvSuggestedCategory,
    bool isCvCorrected = false,
  }) async {
    final trimmedTitle = title.trim();
    final trimmedDescription = description.trim();
    final trimmedCategory = category.trim();
    final trimmedSeverity = severity.trim();
    final trimmedAddress = addressLabel?.trim();
    final trimmedCvCategory = cvSuggestedCategory?.trim();

    if (trimmedTitle.isEmpty) {
      throw Exception('Judul laporan wajib diisi.');
    }
    if (trimmedDescription.isEmpty) {
      throw Exception('Deskripsi laporan wajib diisi.');
    }
    if (!AppConstants.reportCategories.contains(trimmedCategory)) {
      throw Exception('Kategori laporan tidak valid.');
    }
    if (!AppConstants.reportSeverities.contains(trimmedSeverity)) {
      throw Exception('Tingkat keparahan laporan tidak valid.');
    }
    if (!await imageFile.exists()) {
      throw Exception('File foto tidak ditemukan. Silakan pilih foto ulang.');
    }

    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception(
        'Sesi pengguna berakhir. Silakan login kembali untuk mengirim laporan.',
      );
    }

    try {
      final compressedFile = await _compressImage(
        imageFile,
        prefix: 'cekjalan_issue',
      );
      final imageUrl = await _uploadImageToBucket(
        file: compressedFile,
        folder: 'issues',
        keyPrefix: user.id,
      );

      final payload = <String, dynamic>{
        'reporter_id': user.id,
        'title': trimmedTitle,
        'description': trimmedDescription,
        'category': trimmedCategory,
        'severity': trimmedSeverity,
        'status': 'Menunggu',
        'image_url': imageUrl,
        'latitude': latitude,
        'longitude': longitude,
        if (trimmedAddress != null && trimmedAddress.isNotEmpty)
          'address_label': trimmedAddress,
        if (trimmedCvCategory != null && trimmedCvCategory.isNotEmpty)
          'cv_suggested_category': trimmedCvCategory,
        if (isCvCorrected) 'is_cv_corrected': true,
      };

      final inserted = await _insertReportRecord(payload);
      final normalized = <String, dynamic>{
        ...inserted,
        'user_id': inserted['user_id'] ?? inserted['reporter_id'] ?? user.id,
      };
      return Report.fromJson(normalized);
    } on SocketException {
      throw const ReportNetworkException(
        'Tidak ada koneksi internet. Anda dapat menyimpan laporan ke Draft Offline.',
      );
    } on StorageException catch (error) {
      throw Exception('Gagal mengunggah foto laporan: ${error.message}');
    } on PostgrestException catch (error) {
      throw Exception('Gagal menyimpan laporan ke server: ${error.message}');
    } catch (error) {
      final text = error.toString().toLowerCase();
      if (text.contains('socketexception') ||
          text.contains('failed host lookup') ||
          text.contains('network is unreachable') ||
          text.contains('connection refused') ||
          text.contains('connection timed out') ||
          text.contains('clientexception')) {
        throw const ReportNetworkException(
          'Tidak ada koneksi internet. Anda dapat menyimpan laporan ke Draft Offline.',
        );
      }
      if (error is Exception) {
        rethrow;
      }
      throw Exception('Gagal mengirim laporan: $error');
    }
  }

  Future<Report> submitOfflineDraft(OfflineDraft draft) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception(
        'Sesi pengguna berakhir. Silakan login kembali untuk mengirim draf.',
      );
    }

    final localPath = draft.localImagePath.trim();
    if (localPath.isEmpty) {
      throw Exception('Path foto draf tidak tersedia.');
    }

    final localFile = File(localPath);
    if (!await localFile.exists()) {
      throw Exception('File foto lokal tidak ditemukan di perangkat.');
    }

    try {
      final compressedFile = await _compressImage(
        localFile,
        prefix: 'cekjalan_issue',
      );
      final imageUrl = await _uploadImageToBucket(
        file: compressedFile,
        folder: 'issues',
        keyPrefix: user.id,
      );

      final payload = <String, dynamic>{
        'reporter_id': user.id,
        'title': draft.title.trim(),
        'description': draft.description.trim(),
        'category': draft.category,
        'severity': draft.severity,
        'status': 'Menunggu',
        'image_url': imageUrl,
        'latitude': draft.latitude,
        'longitude': draft.longitude,
        if (draft.addressLabel != null && draft.addressLabel!.trim().isNotEmpty)
          'address_label': draft.addressLabel!.trim(),
        if (draft.cvSuggestedCategory != null &&
            draft.cvSuggestedCategory!.trim().isNotEmpty)
          'cv_suggested_category': draft.cvSuggestedCategory!.trim(),
        if (draft.isCvCorrected) 'is_cv_corrected': draft.isCvCorrected,
      };

      final inserted = await _insertReportRecord(payload);
      final normalized = <String, dynamic>{
        ...inserted,
        'user_id': inserted['user_id'] ?? inserted['reporter_id'] ?? user.id,
      };
      return Report.fromJson(normalized);
    } on SocketException {
      throw Exception(
        'Tidak ada koneksi internet. Draf tetap disimpan di perangkat.',
      );
    } on StorageException catch (error) {
      throw Exception('Gagal mengunggah foto laporan: ${error.message}');
    } on PostgrestException catch (error) {
      throw Exception('Gagal mengirim data laporan: ${error.message}');
    } catch (error) {
      final text = error.toString().toLowerCase();
      if (text.contains('socketexception') ||
          text.contains('failed host lookup') ||
          text.contains('network is unreachable') ||
          text.contains('connection refused') ||
          text.contains('connection timed out') ||
          text.contains('clientexception')) {
        throw Exception(
          'Tidak ada koneksi internet. Draf tetap disimpan di perangkat.',
        );
      }
      if (error is Exception) {
        rethrow;
      }
      throw Exception('Gagal mengirim draf laporan: $error');
    }
  }

  Future<File> _compressImage(File sourceFile, {required String prefix}) async {
    final helperFile = await ImageCompressor.compress(sourceFile);
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final targetPath = p.join(
      Directory.systemTemp.path,
      '${prefix}_$timestamp.jpg',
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
          '${prefix}_${timestamp}_q55.jpg',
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

  Future<String> _uploadImageToBucket({
    required File file,
    required String folder,
    required String keyPrefix,
  }) async {
    final ext = p.extension(file.path).toLowerCase();
    final isPng = ext == '.png';
    final fileExt = isPng ? '.png' : '.jpg';
    final contentType = isPng ? 'image/png' : 'image/jpeg';
    final storagePath =
        '$folder/${keyPrefix}_${DateTime.now().millisecondsSinceEpoch}$fileExt';

    await _client.storage
        .from(AppConstants.reportImagesBucket)
        .upload(
          storagePath,
          file,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        );

    return _client.storage
        .from(AppConstants.reportImagesBucket)
        .getPublicUrl(storagePath);
  }

  Future<_JsonMap> _insertReportRecord(
    Map<String, dynamic> initialPayload,
  ) async {
    var payload = Map<String, dynamic>.from(initialPayload);
    const optionalColumns = <String>[
      'address_label',
      'cv_suggested_category',
      'is_cv_corrected',
    ];

    for (var attempt = 0; attempt < 5; attempt++) {
      try {
        final inserted = await _client
            .from('reports')
            .insert(payload)
            .select()
            .single();
        return Map<String, dynamic>.from(inserted);
      } on PostgrestException catch (error) {
        final msg = error.message.toLowerCase();
        var updated = false;

        if (payload.containsKey('reporter_id') && msg.contains('reporter_id')) {
          final value = payload.remove('reporter_id');
          payload['user_id'] = value;
          updated = true;
        } else {
          for (final col in optionalColumns) {
            if (payload.containsKey(col) && msg.contains(col)) {
              payload.remove(col);
              updated = true;
              break;
            }
          }
        }

        if (!updated) {
          rethrow;
        }
      }
    }

    final inserted = await _client
        .from('reports')
        .insert(payload)
        .select()
        .single();
    return Map<String, dynamic>.from(inserted);
  }
}
