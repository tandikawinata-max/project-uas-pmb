import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Akses aman variabel konfigurasi `.env` via `flutter_dotenv`.
abstract final class EnvConfig {
  static String get supabaseUrl => dotenv.env['SUPABASE_URL']?.trim() ?? '';

  static String get supabaseAnonKey =>
      dotenv.env['SUPABASE_ANON_KEY']?.trim() ?? '';
}
