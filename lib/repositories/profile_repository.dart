import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile.dart';

class ProfileRepository {
  final SupabaseClient? _injectedClient;

  ProfileRepository({SupabaseClient? client}) : _injectedClient = client;

  SupabaseClient get _client => _injectedClient ?? Supabase.instance.client;

  Future<UserProfile?> fetchCurrentProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return null;
    }

    try {
      final data = await _client
          .from('profiles')
          .select('id, full_name, email, role, created_at, updated_at')
          .eq('id', user.id)
          .maybeSingle();

      if (data == null) {
        final metadata = user.userMetadata;
        final rawName = (metadata?['full_name'] ?? '').toString().trim();
        return UserProfile(
          id: user.id,
          email: user.email ?? '',
          fullName: rawName.isNotEmpty ? rawName : 'Pengguna',
          role: UserProfile.normalizeRole(metadata?['role']?.toString()),
        );
      }

      return UserProfile.fromJson(
        data,
        fallbackEmail: user.email ?? '',
      );
    } on PostgrestException catch (e) {
      throw Exception('Gagal memuat data profil: ${e.message}');
    } catch (e) {
      if (_isNetworkError(e)) {
        throw Exception(
          'Koneksi jaringan bermasalah. Periksa internet Anda lalu coba lagi.',
        );
      }
      rethrow;
    }
  }

  Future<UserProfile> updateCurrentProfile({
    required String fullName,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('Sesi login tidak ditemukan. Silakan masuk kembali.');
    }

    final cleanName = fullName.trim();
    if (cleanName.isEmpty) {
      throw Exception('Nama lengkap wajib diisi.');
    }

    try {
      final updated = await _client
          .from('profiles')
          .update({
            'full_name': cleanName,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', user.id)
          .select('id, full_name, email, role, created_at, updated_at')
          .maybeSingle();

      await _client.auth.updateUser(
        UserAttributes(
          data: {
            'full_name': cleanName,
          },
        ),
      );

      if (updated != null) {
        return UserProfile.fromJson(
          updated,
          fallbackEmail: user.email ?? '',
        );
      }

      final metadata = user.userMetadata;
      return UserProfile(
        id: user.id,
        email: user.email ?? '',
        fullName: cleanName,
        role: UserProfile.normalizeRole(metadata?['role']?.toString()),
      );
    } on PostgrestException catch (e) {
      throw Exception('Gagal memperbarui profil: ${e.message}');
    } on AuthException catch (e) {
      throw Exception('Gagal menyinkronkan profil akun: ${e.message}');
    } catch (e) {
      if (_isNetworkError(e)) {
        throw Exception(
          'Koneksi jaringan bermasalah. Periksa internet Anda lalu coba lagi.',
        );
      }
      rethrow;
    }
  }

  bool _isNetworkError(Object error) {
    final raw = error.toString().toLowerCase();
    return raw.contains('socket') ||
        raw.contains('network') ||
        raw.contains('failed host lookup') ||
        raw.contains('connection');
  }
}
