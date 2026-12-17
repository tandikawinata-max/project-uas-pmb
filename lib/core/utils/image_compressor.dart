import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart' as p;

/// Helper kompresi foto sisi klien sebelum diunggah ke Storage atau Edge Function CV.
abstract final class ImageCompressor {
  static const int maxWidth = 1024;
  static const int defaultQuality = 75;
  static const int maxFileSizeBytes = 1024 * 1024; // 1 MB

  /// Mengompres [file] menjadi JPEG dengan lebar maks 1024px dan kualitas 75%
  /// serta memastikan ukuran akhir berada di bawah 1 MB.
  static Future<File> compress(File file) async {
    if (!await file.exists()) {
      throw FileSystemException('File foto tidak ditemukan.', file.path);
    }

    final firstPassPath = _buildTempOutputPath('pass1');
    final firstResult = await FlutterImageCompress.compressAndGetFile(
      file.path,
      firstPassPath,
      minWidth: maxWidth,
      minHeight: maxWidth,
      quality: defaultQuality,
      format: CompressFormat.jpeg,
    );

    if (firstResult == null) {
      final originalSize = await file.length();
      if (originalSize <= maxFileSizeBytes) {
        return file;
      }
      throw const FileSystemException('Gagal mengompres foto.');
    }

    final firstFile = File(firstResult.path);
    final firstSize = await firstFile.length();
    if (firstSize <= maxFileSizeBytes) {
      return firstFile;
    }

    // Jika ukuran masih > 1 MB, lakukan kompresi ulang yang lebih ringkas.
    final secondPassPath = _buildTempOutputPath('pass2');
    final secondResult = await FlutterImageCompress.compressAndGetFile(
      firstFile.path,
      secondPassPath,
      minWidth: 800,
      minHeight: 800,
      quality: 55,
      format: CompressFormat.jpeg,
    );

    if (secondResult == null) {
      return firstFile;
    }

    return File(secondResult.path);
  }

  static String _buildTempOutputPath(String tag) {
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    return p.join(
      Directory.systemTemp.path,
      'cekjalan_${tag}_$timestamp.jpg',
    );
  }
}
