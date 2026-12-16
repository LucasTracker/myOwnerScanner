import 'package:my_own_scanner/core/storage/scanned_document.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// SQLite persistence layer for locally archived [ScannedDocument] records.
class DocumentDatabase {
  DocumentDatabase({
    this._databaseFactory,
    this._customDbPath,
  });

  static const String _dbFileName = 'myownscanner.db';
  static const String _tableName = 'documents';
  static const int _dbVersion = 1;

  final DatabaseFactory? _databaseFactory;
  final String? _customDbPath;
  Database? _db;

  Future<Database> _open() async {
    if (_db != null && _db!.isOpen) return _db!;

    final factory = _databaseFactory ?? databaseFactory;
    final path = _customDbPath ?? p.join(await factory.getDatabasesPath(), _dbFileName);
    _db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _dbVersion,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE $_tableName (
              id TEXT PRIMARY KEY,
              title TEXT NOT NULL,
              pdf_path TEXT NOT NULL,
              thumbnail_path TEXT,
              page_count INTEGER NOT NULL DEFAULT 1,
              created_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL,
              exported_uri TEXT
            )
          ''');
        },
      ),
    );
    return _db!;
  }

  Future<void> insertDocument(ScannedDocument document) async {
    final db = await _open();
    await db.insert(
      _tableName,
      document.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<ScannedDocument>> listDocuments() async {
    final db = await _open();
    final rows = await db.query(
      _tableName,
      orderBy: 'created_at DESC',
    );
    return rows.map(ScannedDocument.fromMap).toList();
  }

  Future<ScannedDocument?> getDocumentById(String id) async {
    final db = await _open();
    final rows = await db.query(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ScannedDocument.fromMap(rows.first);
  }

  Future<void> updateDocumentTitle(
    String id,
    String newTitle, {
    DateTime? updatedAt,
  }) async {
    final db = await _open();
    await db.update(
      _tableName,
      {
        'title': newTitle,
        'updated_at': (updatedAt ?? DateTime.now()).millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> updateExportedUri(String id, String? exportedUri) async {
    final db = await _open();
    await db.update(
      _tableName,
      {
        'exported_uri': exportedUri,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteDocument(String id) async {
    final db = await _open();
    await db.delete(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> countDocuments() async {
    final db = await _open();
    final result = await db.rawQuery('SELECT COUNT(*) AS cnt FROM $_tableName');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = null;
  }
}
