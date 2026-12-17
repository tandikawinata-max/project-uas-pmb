import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/offline_draft.dart';

/// Repository untuk manajemen draft laporan offline pada SQLite (`offline_drafts`).
class OfflineDraftRepository {
  static const String _databaseName = 'cek_jalan.db';
  static const int _databaseVersion = 1;
  static const String tableName = 'offline_drafts';

  final String? _customDbPath;
  Database? _database;

  OfflineDraftRepository({String? databasePath})
      : _customDbPath = databasePath;

  Future<Database> _getDatabase() async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }

    final dbPath =
        _customDbPath ?? p.join(await getDatabasesPath(), _databaseName);

    _database = await openDatabase(
      dbPath,
      version: _databaseVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS $tableName (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            local_image_path TEXT NOT NULL,
            title TEXT NOT NULL,
            description TEXT NOT NULL,
            category TEXT NOT NULL,
            severity TEXT NOT NULL,
            latitude REAL NOT NULL,
            longitude REAL NOT NULL,
            address_label TEXT,
            cv_suggested_category TEXT,
            is_cv_corrected INTEGER NOT NULL DEFAULT 0,
            sync_status TEXT NOT NULL DEFAULT 'pending',
            error_message TEXT,
            created_at TEXT NOT NULL
          )
        ''');
      },
    );
    return _database!;
  }

  /// Mengambil seluruh draf laporan dari tabel SQLite `offline_drafts`.
  Future<List<OfflineDraft>> fetchDrafts() async {
    try {
      final db = await _getDatabase();
      final rows = await db.query(
        tableName,
        orderBy: 'created_at DESC, id DESC',
      );
      return rows.map(OfflineDraft.fromMap).toList();
    } catch (error) {
      throw Exception('Gagal membaca draf offline lokal: $error');
    }
  }

  /// Menyimpan draf laporan baru ke tabel SQLite `offline_drafts`.
  Future<int> saveDraft(OfflineDraft draft) async {
    try {
      final db = await _getDatabase();
      final data = draft.toMap()..remove('id');
      return await db.insert(
        tableName,
        data,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (error) {
      throw Exception('Gagal menyimpan draf offline lokal: $error');
    }
  }

  /// Memperbarui status draf menjadi `failed` beserta pesan errornya.
  Future<void> markDraftFailed(int id, String errorMessage) async {
    try {
      final db = await _getDatabase();
      await db.update(
        tableName,
        <String, dynamic>{
          'sync_status': 'failed',
          'error_message': errorMessage,
        },
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
    } catch (error) {
      throw Exception('Gagal memperbarui status draf: $error');
    }
  }

  /// Memperbarui status draf kembali menjadi `pending` dan menghapus pesan error.
  Future<void> markDraftPending(int id) async {
    try {
      final db = await _getDatabase();
      await db.update(
        tableName,
        <String, dynamic>{
          'sync_status': 'pending',
          'error_message': null,
        },
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
    } catch (error) {
      throw Exception('Gagal memperbarui status draf: $error');
    }
  }

  /// Menghapus draf dari tabel SQLite `offline_drafts` berdasarkan [id].
  Future<void> deleteDraft(int id) async {
    try {
      final db = await _getDatabase();
      await db.delete(
        tableName,
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
    } catch (error) {
      throw Exception('Gagal menghapus draf offline lokal: $error');
    }
  }

  /// Menutup koneksi database SQLite lokal jika sedang terbuka.
  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
      _database = null;
    }
  }
}
