import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_repository.dart';

class ProfileRepository {
  final SupabaseClient _client;

  ProfileRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  Future<UserProfile?> fetchCurrentProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return null;
    }

    try {
      final data = await _client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (data == null) {
        final metadata = user.userMetadata;
        return UserProfile(
          id: user.id,
          email: user.email ?? '',
          fullName: (metadata?['full_name'] ?? 'Pengguna').toString(),
          phone: (metadata?['phone'] ?? '').toString(),
          role: (metadata?['role'] ?? 'masyarakat').toString(),
        );
      }

      return UserProfile.fromMap(
        data,
        fallbackEmail: user.email ?? '',
      );
    } on PostgrestException catch (e) {
      throw Exception('Gagal memuat data profil: ${e.message}');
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

  Future<UserProfile> updateCurrentProfile({
    required String fullName,
    required String phone,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('Sesi login tidak ditemukan. Silakan masuk kembali.');
    }

    final cleanName = fullName.trim();
    final cleanPhone = phone.trim();

    try {
      final updated = await _client
          .from('profiles')
          .update({
            'full_name': cleanName,
            'phone': cleanPhone,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', user.id)
          .select()
          .maybeSingle();

      await _client.auth.updateUser(
        UserAttributes(
          data: {
            'full_name': cleanName,
            'phone': cleanPhone,
          },
        ),
      );

      if (updated != null) {
        return UserProfile.fromMap(
          updated,
          fallbackEmail: user.email ?? '',
        );
      }

      final metadata = user.userMetadata;
      return UserProfile(
        id: user.id,
        email: user.email ?? '',
        fullName: cleanName,
        phone: cleanPhone,
        role: (metadata?['role'] ?? 'masyarakat').toString(),
      );
    } on PostgrestException catch (e) {
      throw Exception('Gagal memperbarui profil: ${e.message}');
    } on AuthException catch (e) {
      throw Exception('Gagal menyinkronkan profil akun: ${e.message}');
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
}