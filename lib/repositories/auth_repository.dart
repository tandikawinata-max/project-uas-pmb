import 'package:supabase_flutter/supabase_flutter.dart';

class UserProfile {
  final String id;
  final String email;
  final String fullName;
  final String phone;
  final String role;
  final String? avatarUrl;

  const UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    this.phone = '',
    required this.role,
    this.avatarUrl,
  });

  factory UserProfile.fromMap(
    Map<String, dynamic> map, {
    String fallbackEmail = '',
  }) {
    return UserProfile(
      id: (map['id'] ?? '').toString(),
      email: (map['email'] ?? fallbackEmail).toString(),
      fullName: (map['full_name'] ?? map['name'] ?? 'Pengguna').toString(),
      phone: (map['phone'] ?? '').toString(),
      role: (map['role'] ?? 'masyarakat').toString(),
      avatarUrl: map['avatar_url']?.toString(),
    );
  }
}

class AuthRepository {
  final SupabaseClient _client;

  AuthRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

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
      final raw = e.toString().toLowerCase();
      if (raw.contains('socket') ||
          raw.contains('network') ||
          raw.contains('failed host lookup') ||
          raw.contains('connection')) {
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
    String phone = '',
  }) async {
    final cleanEmail = email.trim();
    final cleanName = fullName.trim();
    final cleanPhone = phone.trim();
    final normalizedRole =
        role.trim().toLowerCase() == 'petugas' ? 'petugas' : 'masyarakat';

    try {
      final response = await _client.auth.signUp(
        email: cleanEmail,
        password: password,
        data: {
          'full_name': cleanName,
          'phone': cleanPhone,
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
            'phone': cleanPhone,
            'role': normalizedRole,
          });
        } on PostgrestException {
          // Diabaikan jika baris profil sudah otomatis dibuat oleh trigger database
        }
      }

      return UserProfile(
        id: user.id,
        email: cleanEmail,
        fullName: cleanName,
        phone: cleanPhone,
        role: normalizedRole,
      );
    } on AuthException catch (e) {
      throw Exception(_mapAuthError(e.message));
    } catch (e) {
      final raw = e.toString().toLowerCase();
      if (raw.contains('socket') ||
          raw.contains('network') ||
          raw.contains('failed host lookup') ||
          raw.contains('connection')) {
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
        .select()
        .eq('id', userId)
        .maybeSingle();

    if (data == null) {
      final metadata = _client.auth.currentUser?.userMetadata;
      final metadataRole =
          metadata?['role']?.toString() ?? 'masyarakat';
      final metadataName =
          metadata?['full_name']?.toString() ?? 'Pengguna';
      final metadataPhone =
          metadata?['phone']?.toString() ?? '';
      final metadataAvatarUrl = metadata?['avatar_url']?.toString();

      return UserProfile(
        id: userId,
        email: fallbackEmail,
        fullName: metadataName,
        phone: metadataPhone,
        role: metadataRole,
        avatarUrl: metadataAvatarUrl,
      );
    }

    return UserProfile.fromMap(data, fallbackEmail: fallbackEmail);
  }

  Future<void> logout() async {
    await _client.auth.signOut();
  }

  bool get hasActiveSession => _client.auth.currentSession != null;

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