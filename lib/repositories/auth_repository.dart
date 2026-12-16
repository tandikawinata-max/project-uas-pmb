import 'package:supabase_flutter/supabase_flutter.dart';

class UserProfile {
  final String id;
  final String email;
  final String fullName;
  final String role;

  const UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
  });

  factory UserProfile.fromMap(Map<String, dynamic> map, {String fallbackEmail = ''}) {
    return UserProfile(
      id: (map['id'] ?? '').toString(),
      email: (map['email'] ?? fallbackEmail).toString(),
      fullName: (map['full_name'] ?? map['name'] ?? 'Pengguna').toString(),
      role: (map['role'] ?? 'masyarakat').toString(),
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
        throw Exception('Koneksi jaringan bermasalah. Periksa internet Anda lalu coba lagi.');
      }
      rethrow;
    }
  }

  Future<UserProfile> fetchUserProfile({
    required String userId,
    String fallbackEmail = '',
  }) async {
    // Sesuaikan nama tabel ('profiles') dan kolomnya dengan supabase/schema.sql
    final data = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();

    if (data == null) {
      final metadataRole =
          _client.auth.currentUser?.userMetadata?['role']?.toString() ?? 'masyarakat';
      final metadataName =
          _client.auth.currentUser?.userMetadata?['full_name']?.toString() ?? 'Pengguna';

      return UserProfile(
        id: userId,
        email: fallbackEmail,
        fullName: metadataName,
        role: metadataRole,
      );
    }

    return UserProfile.fromMap(data, fallbackEmail: fallbackEmail);
  }

  Future<void> logout() async {
    await _client.auth.signOut();
  }

  String _mapAuthError(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'Email atau kata sandi salah.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Email belum terverifikasi. Silakan cek kotak masuk email Anda.';
    }
    if (lower.contains('too many requests')) {
      return 'Terlalu banyak percobaan masuk. Coba lagi beberapa saat.';
    }
    return message.isNotEmpty ? message : 'Gagal masuk ke akun.';
  }
}