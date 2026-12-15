import 'package:flutter/material.dart';

/// Palet warna terpusat aplikasi CekJalan.
/// Seluruh Screen dan Widget wajib merujuk ke konstanta di kelas ini.
abstract final class AppColors {
  // Warna utama & permukaan
  static const Color primary = Color(0xFF1E3A5F);
  static const Color accent = Color(0xFFF59E0B);
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE2E8F0);

  // Warna teks netral
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Warna semantik tingkat keparahan (Severity)
  static const Color severityRingan = Color(0xFF16A34A);
  static const Color severitySedang = Color(0xFFD97706);
  static const Color severityBahaya = Color(0xFFDC2626);

  // Warna semantik status laporan
  static const Color statusMenunggu = Color(0xFF64748B);
  static const Color statusDiproses = Color(0xFF2563EB);
  static const Color statusSelesai = Color(0xFF16A34A);

  /// Mengembalikan warna semantik berdasarkan label tingkat keparahan.
  static Color bySeverity(String severity) {
    switch (severity.trim().toLowerCase()) {
      case 'ringan':
        return severityRingan;
      case 'sedang':
        return severitySedang;
      case 'bahaya':
        return severityBahaya;
      default:
        return statusMenunggu;
    }
  }

  /// Mengembalikan warna semantik berdasarkan label status laporan.
  static Color byStatus(String status) {
    switch (status.trim().toLowerCase()) {
      case 'menunggu':
        return statusMenunggu;
      case 'diproses':
        return statusDiproses;
      case 'selesai':
        return statusSelesai;
      default:
        return statusMenunggu;
    }
  }
}
