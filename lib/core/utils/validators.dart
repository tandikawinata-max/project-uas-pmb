/// Kumpulan validator input form standar UI untuk seluruh screen CekJalan.
abstract final class Validators {
  static const int minReportTitleLength = 5;
  static const int minReportDescriptionLength = 10;
  static const int minPasswordLength = 6;

  static final RegExp _emailPattern = RegExp(
    r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
  );

  static String? requiredField(String? value, {String label = 'Field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi';
    }
    return null;
  }

  static String? minLength(
    String? value, {
    required int min,
    String label = 'Field',
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.length < min) {
      return '$label minimal $min karakter';
    }
    return null;
  }

  static String? reportTitle(String? value) {
    return requiredField(value, label: 'Judul laporan') ??
        minLength(value, min: minReportTitleLength, label: 'Judul laporan');
  }

  static String? reportDescription(String? value) {
    return requiredField(value, label: 'Deskripsi laporan') ??
        minLength(
          value,
          min: minReportDescriptionLength,
          label: 'Deskripsi laporan',
        );
  }

  static String? email(String? value) {
    final requiredError = requiredField(value, label: 'Email');
    if (requiredError != null) return requiredError;
    if (!_emailPattern.hasMatch(value!.trim())) {
      return 'Format email tidak valid';
    }
    return null;
  }

  static String? password(
    String? value, {
    int min = minPasswordLength,
    String label = 'Password',
  }) {
    return requiredField(value, label: label) ??
        minLength(value, min: min, label: label);
  }
}
