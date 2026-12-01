import 'dart:io';

import 'package:fatoora_scan/src/data/receipt_store.dart';
import 'package:fatoora_scan/src/data/sqlite_store.dart';
import 'package:fatoora_scan/src/domain/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Receipt sample(String m, DateTime d) => Receipt(
      merchant: m,
      date: d,
      category: ExpenseCategory.food,
      items: const [LineItem(name: 'لاتيه', quantity: 2, total: 3000)],
      subtotal: 6000,
      vat: 900,
      total: 6900,
      vatNumber: '300123456700003',
      flags: {ReviewFlag.vatEstimated},
      rawText: 'raw',
      createdAt: DateTime(2026, 3, 15, 10),
    );

/// The same behaviour is required from both stores.
void storeContract(String name, Future<ReceiptStore> Function() make) {
  group(name, () {
    late ReceiptStore s;
    setUp(() async => s = await make());

    test('insert, read back, newest first', () async {
      await s.save(sample('Old', DateTime(2026, 1, 5)));
      final b = await s.save(sample('New', DateTime(2026, 3, 15)));
      expect(b.id, isNotNull);
      final all = await s.all();
      expect(all.map((r) => r.merchant), ['New', 'Old']);
      final r = all.first;
      expect(r.date, DateTime(2026, 3, 15));
      expect(r.items.single, const LineItem(name: 'لاتيه', quantity: 2, total: 3000));
      expect([r.subtotal, r.vat, r.total], [6000, 900, 6900]);
      expect(r.vatNumber, '300123456700003');
      expect(r.flags, {ReviewFlag.vatEstimated});
      expect(r.category, ExpenseCategory.food);
    });

    test('type and photo path round trip', () async {
      await s.save(sample('A', DateTime(2026, 2, 1)).copyWith(
          type: ReceiptType.refund, photoPath: 'receipt_photos/1.jpg'));
      final all = await s.all();
      expect(all.single.type, ReceiptType.refund);
      expect(all.single.photoPath, 'receipt_photos/1.jpg');
      // default stays purchase
      await s.save(sample('B', DateTime(2026, 2, 2)));
      final both = await s.all();
      expect(both.first.type, ReceiptType.purchase); // newest first
      expect(both.last.type, ReceiptType.refund);
    });

    test('update keeps the id', () async {
      final a = await s.save(sample('A', DateTime(2026, 2, 1)));
      await s.save(a.copyWith(merchant: 'A2', category: ExpenseCategory.fuel));
      final all = await s.all();
      expect(all.length, 1);
      expect(all.single.merchant, 'A2');
      expect(all.single.category, ExpenseCategory.fuel);
    });

    test('delete and deleteAll', () async {
      final a = await s.save(sample('A', DateTime(2026, 2, 1)));
      await s.save(sample('B', DateTime(2026, 2, 2)));
      await s.setLearned('a', ExpenseCategory.fuel);
      await s.delete(a.id!);
      expect((await s.all()).single.merchant, 'B');
      await s.deleteAll();
      expect(await s.all(), isEmpty);
      expect(await s.learnedCategories(), isEmpty);
    });

    test('learned categories and settings', () async {
      await s.setLearned('fresh mart', ExpenseCategory.shopping);
      await s.setLearned('fresh mart', ExpenseCategory.groceries);
      expect(await s.learnedCategories(), {'fresh mart': ExpenseCategory.groceries});
      expect(await s.getSetting('lang'), isNull);
      await s.setSetting('lang', 'en');
      await s.setSetting('lang', 'ar');
      expect(await s.getSetting('lang'), 'ar');
    });
  });
}

void main() {
  sqfliteFfiInit();
  storeContract('memory store', () async => MemoryReceiptStore());

  test('sqlite v1 database migrates, old rows become purchases', () async {
    final dir = Directory.systemTemp.createTempSync('fatoora_mig');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/old.db';
    final db = await databaseFactoryFfi.openDatabase(path,
        options: OpenDatabaseOptions(version: 1, onCreate: (db, _) async {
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
  created_at TEXT NOT NULL
)''');
      await db.execute('CREATE INDEX receipts_date ON receipts(date)');
      await db.execute(
          'CREATE TABLE merchant_categories (key TEXT PRIMARY KEY, category TEXT NOT NULL)');
      await db.execute(
          'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
    }));
    await db.insert('receipts', {
      'merchant': 'old shop',
      'date': '2026-01-05',
      'category': 'food',
      'subtotal': 100,
      'vat': 15,
      'total': 115,
      'vat_number': null,
      'items': '[]',
      'flags': '',
      'raw_text': '',
      'created_at': '2026-01-05T10:00:00.000',
    });
    await db.close();

    final store = await SqliteReceiptStore.open(databaseFactoryFfi, path);
    final rows = await store.all();
    expect(rows.single.merchant, 'old shop');
    expect(rows.single.type, ReceiptType.purchase);
    expect(rows.single.photoPath, isNull);
    // and the store still works after the upgrade
    await store.save(sample('new', DateTime(2026, 2, 1))
        .copyWith(type: ReceiptType.refund, photoPath: 'p.jpg'));
    expect((await store.all()).first.photoPath, 'p.jpg');
    await store.close();
  });

  var n = 0;
  storeContract('sqlite store', () async {
    // A fresh file per test: the ffi in-memory database is shared.
    final dir = Directory.systemTemp.createTempSync('fatoora_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    return SqliteReceiptStore.open(databaseFactoryFfi, '${dir.path}/t${n++}.db');
  });
}
