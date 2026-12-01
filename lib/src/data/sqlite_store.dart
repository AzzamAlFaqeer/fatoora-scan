import 'package:sqflite/sqflite.dart';

import '../domain/models.dart';
import 'receipt_store.dart';

/// SQLite storage on the device. The factory is a parameter so that tests can
/// pass the desktop (ffi) factory.
class SqliteReceiptStore implements ReceiptStore {
  SqliteReceiptStore._(this._db);

  final Database _db;

  static Future<SqliteReceiptStore> open(
      DatabaseFactory factory, String path) async {
    final db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, _) async {
          await db.execute('''
CREATE TABLE receipts (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  merchant TEXT NOT NULL,
  date TEXT NOT NULL,
  category TEXT NOT NULL,
  subtotal INTEGER NOT NULL,
  vat INTEGER NOT NULL,
  total INTEGER NOT NULL,
  vat_number TEXT,
  items TEXT NOT NULL,
  flags TEXT NOT NULL,
  raw_text TEXT NOT NULL,
  type TEXT NOT NULL DEFAULT 'purchase',
  photo_path TEXT,
  created_at TEXT NOT NULL
)''');
          await db.execute('CREATE INDEX receipts_date ON receipts(date)');
          await db.execute(
              'CREATE TABLE merchant_categories (key TEXT PRIMARY KEY, category TEXT NOT NULL)');
          await db.execute(
              'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
        },
        onUpgrade: (db, oldVersion, _) async {
          // v1 -> v2: receipts gain a type (existing rows are purchases) and
          // an optional photo path.
          if (oldVersion < 2) {
            await db.execute(
                "ALTER TABLE receipts ADD COLUMN type TEXT NOT NULL DEFAULT 'purchase'");
            await db.execute('ALTER TABLE receipts ADD COLUMN photo_path TEXT');
          }
        },
      ),
    );
    return SqliteReceiptStore._(db);
  }

  Future<void> close() => _db.close();

  Map<String, Object?> _toRow(Receipt r) => {
        'merchant': r.merchant,
        'date': dayKey(r.date),
        'category': r.category.name,
        'subtotal': r.subtotal,
        'vat': r.vat,
        'total': r.total,
        'vat_number': r.vatNumber,
        'items': r.itemsJson(),
        'flags': r.flags.map((f) => f.name).join(','),
        'raw_text': r.rawText,
        'type': r.type.name,
        'photo_path': r.photoPath,
        'created_at': r.createdAt.toIso8601String(),
      };

  Receipt _fromRow(Map<String, Object?> m) {
    final d = DateTime.parse(m['date'] as String);
    final flags = (m['flags'] as String)
        .split(',')
        .where((s) => s.isNotEmpty)
        .map(ReviewFlag.fromName)
        .whereType<ReviewFlag>()
        .toSet();
    return Receipt(
      id: m['id'] as int,
      merchant: m['merchant'] as String,
      date: DateTime(d.year, d.month, d.day),
      category: ExpenseCategory.fromName(m['category'] as String?),
      subtotal: m['subtotal'] as int,
      vat: m['vat'] as int,
      total: m['total'] as int,
      vatNumber: m['vat_number'] as String?,
      items: Receipt.itemsFromJson(m['items'] as String),
      flags: flags,
      rawText: m['raw_text'] as String,
      type: ReceiptType.fromName(m['type'] as String?),
      photoPath: m['photo_path'] as String?,
      createdAt: DateTime.parse(m['created_at'] as String),
    );
  }

  @override
  Future<List<Receipt>> all() async {
    final rows = await _db.query('receipts', orderBy: 'date DESC, id DESC');
    return rows.map(_fromRow).toList();
  }

  @override
  Future<Receipt> save(Receipt r) async {
    if (r.id == null) {
      final id = await _db.insert('receipts', _toRow(r));
      return r.copyWith(id: id);
    }
    await _db.update('receipts', _toRow(r), where: 'id = ?', whereArgs: [r.id]);
    return r;
  }

  @override
  Future<void> delete(int id) =>
      _db.delete('receipts', where: 'id = ?', whereArgs: [id]);

  @override
  Future<void> deleteAll() async {
    await _db.delete('receipts');
    await _db.delete('merchant_categories');
  }

  @override
  Future<Map<String, ExpenseCategory>> learnedCategories() async {
    final rows = await _db.query('merchant_categories');
    return {
      for (final r in rows)
        r['key'] as String: ExpenseCategory.fromName(r['category'] as String?)
    };
  }

  @override
  Future<void> setLearned(String merchantKey, ExpenseCategory category) =>
      _db.insert(
        'merchant_categories',
        {'key': merchantKey, 'category': category.name},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  @override
  Future<String?> getSetting(String key) async {
    final rows = await _db.query('settings', where: 'key = ?', whereArgs: [key]);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  @override
  Future<void> setSetting(String key, String value) => _db.insert(
        'settings',
        {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
}
