import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile.dart';

class AuthRepository {
  final SupabaseClient? _injectedClient;

  AuthRepository({SupabaseClient? client}) : _injectedClient = client;

  SupabaseClient get _client => _injectedClient ?? Supabase.instance.client;

  bool get hasActiveSession => _client.auth.currentSession != null;

  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      final user = response.user;
      if (user == null) {
        throw Exception('Akun tidak ditemukan atau sesi gagal dibuat.');
      }

      return await fetchUserProfile(
        userId: user.id,
        fallbackEmail: user.email ?? email.trim(),
      );
    } on AuthException catch (e) {
      throw Exception(_mapAuthError(e.message));
    } on PostgrestException catch (e) {
      throw Exception('Gagal memuat profil pengguna: ${e.message}');
    } catch (e) {
      if (_isNetworkError(e)) {
        throw Exception(
          'Koneksi jaringan bermasalah. Periksa internet Anda lalu coba lagi.',
        );
      }
      rethrow;
    }
  }

  Future<UserProfile> register({
    required String fullName,
    required String email,
    required String password,
    required String role,
  }) async {
    final cleanEmail = email.trim();
    final cleanName = fullName.trim();
    final normalizedRole = UserProfile.normalizeRole(role);

    try {
      final response = await _client.auth.signUp(
        email: cleanEmail,
        password: password,
        data: {
          'full_name': cleanName,
          'role': normalizedRole,
        },
      );

      final user = response.user;
      if (user == null) {
        throw Exception('Pendaftaran gagal. Silakan coba kembali.');
      }

      if (_client.auth.currentSession != null) {
        try {
          await _client.from('profiles').upsert({
            'id': user.id,
            'email': cleanEmail,
            'full_name': cleanName,
            'role': normalizedRole,
          });
        } on PostgrestException {
          // Diabaikan jika baris profil sudah otomatis dibuat oleh trigger database.
        }
      }

      return UserProfile(
        id: user.id,
        email: cleanEmail,
        fullName: cleanName.isNotEmpty ? cleanName : 'Pengguna',
        role: normalizedRole,
      );
    } on AuthException catch (e) {
      throw Exception(_mapAuthError(e.message));
    } catch (e) {
      if (_isNetworkError(e)) {
        throw Exception(
          'Koneksi jaringan bermasalah. Periksa internet Anda lalu coba lagi.',
        );
      }
      final cleaned = e.toString().replaceFirst('Exception: ', '');
      throw Exception(
        cleaned.isNotEmpty ? cleaned : 'Gagal mendaftarkan akun.',
      );
    }
  }

  Future<UserProfile> fetchUserProfile({
    required String userId,
    String fallbackEmail = '',
  }) async {
    final data = await _client
        .from('profiles')
        .select('id, full_name, email, role, created_at, updated_at')
        .eq('id', userId)
        .maybeSingle();

    if (data == null) {
      final metadata = _client.auth.currentUser?.userMetadata;
      final metadataRole = UserProfile.normalizeRole(
        metadata?['role']?.toString(),
      );
      final rawMetadataName = (metadata?['full_name'] ?? '').toString().trim();

      return UserProfile(
        id: userId,
        email: fallbackEmail,
        fullName: rawMetadataName.isNotEmpty ? rawMetadataName : 'Pengguna',
        role: metadataRole,
      );
    }

    return UserProfile.fromJson(data, fallbackEmail: fallbackEmail);
  }

  Future<void> logout() async {
    await _client.auth.signOut();
  }

  bool _isNetworkError(Object error) {
    final raw = error.toString().toLowerCase();
    return raw.contains('socket') ||
        raw.contains('network') ||
        raw.contains('failed host lookup') ||
        raw.contains('connection');
  }

  String _mapAuthError(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'Email atau kata sandi salah.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Email belum terverifikasi. Silakan cek kotak masuk email Anda.';
    }
    if (lower.contains('already registered') ||
        lower.contains('user already exists')) {
      return 'Email ini sudah terdaftar. Silakan gunakan email lain atau masuk.';
    }
    if (lower.contains('weak password') ||
        lower.contains('password should be at least')) {
      return 'Kata sandi terlalu lemah (minimal 6 karakter).';
    }
    if (lower.contains('too many requests')) {
      return 'Terlalu banyak percobaan. Coba lagi beberapa saat.';
    }
    return message.isNotEmpty ? message : 'Terjadi kesalahan autentikasi.';
  }
}
