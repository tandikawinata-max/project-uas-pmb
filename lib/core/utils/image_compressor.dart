import 'dart:io';

/// Helper kompresi foto sisi klien sebelum upload/scan CV.
abstract final class ImageCompressor {
  // TODO: Implementasi kompresi foto (< 1 MB) menggunakan flutter_image_compress.
  static Future<File> compress(File file) async {
    return file;
  }
}
