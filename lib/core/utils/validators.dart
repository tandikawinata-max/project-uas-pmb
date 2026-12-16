/// Kumpulan validator input form standar UI untuk seluruh screen CekJalan.
abstract final class Validators {
  // TODO: Lengkapi aturan validasi input sesuai kebutuhan form di docs/TASKS.md.
  static String? requiredField(String? value, {String label = 'Field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi';
    }
    return null;
  }
}
