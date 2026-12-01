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
  var n = 0;
  storeContract('sqlite store', () async {
    // A fresh file per test: the ffi in-memory database is shared.
    final dir = Directory.systemTemp.createTempSync('fatoora_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    return SqliteReceiptStore.open(databaseFactoryFfi, '${dir.path}/t${n++}.db');
  });
}
