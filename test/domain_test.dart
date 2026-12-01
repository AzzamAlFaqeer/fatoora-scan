import 'package:fatoora_scan/src/domain/categorizer.dart';
import 'package:fatoora_scan/src/domain/csv_export.dart';
import 'package:fatoora_scan/src/domain/models.dart';
import 'package:fatoora_scan/src/domain/money.dart';
import 'package:fatoora_scan/src/domain/monthly_summary.dart';
import 'package:fatoora_scan/src/domain/text_normalizer.dart';
import 'package:flutter_test/flutter_test.dart';

Receipt rec(String merchant, DateTime d, ExpenseCategory c, int total,
        {List<LineItem> items = const [],
        Set<ReviewFlag> flags = const {},
        ReceiptType type = ReceiptType.purchase}) =>
    Receipt(
      merchant: merchant,
      date: d,
      category: c,
      type: type,
      items: items,
      subtotal: total - vatOfInclusive(total),
      vat: vatOfInclusive(total),
      total: total,
      flags: flags,
      createdAt: DateTime(2026, 1, 1),
    );

void main() {
  group('money', () {
    test('parse and format', () {
      expect(parseHalalas('115'), 11500);
      expect(parseHalalas('115.5'), 11550);
      expect(parseHalalas('1,234.05'), 123405);
      expect(parseHalalas('abc'), isNull);
      expect(parseHalalas(''), isNull);
      expect(formatPlain(5), '0.05');
      expect(formatMoney(123456789), '1,234,567.89');
      expect(formatMoney(99), '0.99');
    });
    test('15% VAT arithmetic', () {
      expect(vatOfInclusive(11500), 1500);
      expect(vatOfExclusive(10000), 1500);
      expect(vatOfInclusive(5750), 750);
    });
  });

  group('text normalizer', () {
    test('Arabic-Indic digits and separators', () {
      expect(normalizeDigits('١٢٣٫٤٥'), '123.45');
      expect(normalizeDigits('۱۲۳'), '123');
      expect(normalizeDigits('١٬٢٣٤'), '1,234');
    });
    test('matchKey folds hamza, ta marbuta, diacritics', () {
      expect(matchKey('الإجمالي'), matchKey('الاجمالي'));
      expect(matchKey('فاتورَة'), matchKey('فاتوره'));
    });
  });

  group('categorizer', () {
    final c = Categorizer();
    test('Arabic and English merchants', () {
      expect(c.guess('مقهى النخيل', []).category, ExpenseCategory.food);
      expect(c.guess('Green Leaf Pharmacy', []).category, ExpenseCategory.health);
      expect(c.guess('محطة الطريق للوقود', []).category, ExpenseCategory.fuel);
      expect(c.guess('بقالة الواحة', []).category, ExpenseCategory.groceries);
    });
    test('unknown merchant is other with score 0', () {
      final g = c.guess('Zxqv Trading', []);
      expect(g.category, ExpenseCategory.other);
      expect(g.score, 0);
    });
    test('item words count, merchant words weigh more', () {
      final items = [const LineItem(name: 'Latte', total: 1000)];
      expect(c.guess('Zxqv', items).category, ExpenseCategory.food);
      // merchant says pharmacy (3), one item says coffee (1)
      expect(c.guess('Nile Pharmacy', items).category, ExpenseCategory.health);
    });
    test('whole words only: "taxi" is not "tax", "hotel" is not "tel"', () {
      expect(c.guess('City Taxi', []).category, ExpenseCategory.transport);
    });
    test('learned merchant beats keywords and ignores branch numbers', () {
      final l = Categorizer();
      l.learn('Fresh Mart #12', ExpenseCategory.shopping);
      expect(l.guess('FRESH MART', []).category, ExpenseCategory.shopping);
      expect(l.guess('Fresh Mart 7', []).category, ExpenseCategory.shopping);
      expect(c.guess('Fresh Mart', []).category, ExpenseCategory.groceries);
    });
  });

  group('csv', () {
    String lab(ExpenseCategory c) => c.name;
    String tlab(ReceiptType t) => t.name;
    test('BOM, CRLF, header, one row per receipt sorted by date', () {
      final csv = receiptsToCsv([
        rec('B', DateTime(2026, 3, 2), ExpenseCategory.food, 11500),
        rec('A', DateTime(2026, 3, 1), ExpenseCategory.fuel, 5750),
      ], categoryLabel: lab, typeLabel: tlab);
      expect(csv.startsWith(csvBom), isTrue);
      final lines = csv.substring(1).split('\r\n');
      expect(lines.length, 4); // header + 2 + trailing empty
      expect(lines[1], startsWith('2026-03-01,A,fuel,purchase,50.00,7.50,57.50,SAR'));
      expect(lines[2], startsWith('2026-03-02,B,food,purchase,100.00,15.00,115.00,SAR'));
    });
    test('quotes commas and quotes, keeps Arabic', () {
      final csv = receiptsToCsv([
        rec('مقهى "النخيل", فرع 2', DateTime(2026, 3, 1), ExpenseCategory.food, 100),
      ], categoryLabel: lab, typeLabel: tlab);
      expect(csv, contains('"مقهى ""النخيل"", فرع 2"'));
    });
    test('formula injection is neutralised', () {
      final csv = receiptsToCsv([
        rec('=HYPERLINK("http://x")', DateTime(2026, 3, 1), ExpenseCategory.other, 100),
        rec('+1', DateTime(2026, 3, 2), ExpenseCategory.other, 100),
      ], categoryLabel: lab, typeLabel: tlab);
      expect(csv, contains("\"'=HYPERLINK"));
      expect(csv, contains(",'+1,"));
    });
    test('invoice type is exported', () {
      final csv = receiptsToCsv([
        rec('A', DateTime(2026, 3, 1), ExpenseCategory.food, 6900,
            type: ReceiptType.refund),
      ], categoryLabel: lab, typeLabel: tlab);
      expect(csv, contains(',refund,'));
    });
    test('items and review flags are exported', () {
      final csv = receiptsToCsv([
        rec('A', DateTime(2026, 3, 1), ExpenseCategory.food, 6900,
            items: [const LineItem(name: 'Latte', quantity: 2, total: 3000)],
            flags: {ReviewFlag.vatEstimated}),
      ], categoryLabel: lab, typeLabel: tlab);
      expect(csv, contains('Latte x2 30.00'));
      expect(csv, contains('vatEstimated'));
    });
  });

  group('monthly summary', () {
    final all = [
      rec('a', DateTime(2026, 3, 1), ExpenseCategory.food, 11500),
      rec('b', DateTime(2026, 3, 20), ExpenseCategory.food, 5750),
      rec('c', DateTime(2026, 3, 25), ExpenseCategory.fuel, 9200),
      rec('d', DateTime(2026, 4, 2), ExpenseCategory.bills, 1000),
      rec('e', DateTime(2025, 3, 2), ExpenseCategory.bills, 1000),
    ];
    test('totals and categories for one month only', () {
      final s = summarize(all, 2026, 3);
      expect(s.count, 3);
      expect(s.total, 26450);
      expect(s.vat, 1500 + 750 + 1200);
      expect(s.subtotal + s.vat, s.total);
      expect(s.byCategory[ExpenseCategory.food], 17250);
      expect(s.ranked.first.key, ExpenseCategory.food);
    });
    test('refunds subtract from the totals', () {
      final withRefund = [
        ...all,
        rec('r', DateTime(2026, 3, 10), ExpenseCategory.food, 2300,
            type: ReceiptType.refund),
      ];
      final s = summarize(withRefund, 2026, 3);
      expect(s.count, 4);
      expect(s.total, 26450 - 2300);
      expect(s.vat, 1500 + 750 + 1200 - 300);
      expect(s.byCategory[ExpenseCategory.food], 17250 - 2300);
    });
    test('empty month', () {
      final s = summarize(all, 2026, 5);
      expect(s.count, 0);
      expect(s.total, 0);
    });
    test('months list newest first, no duplicates', () {
      expect(monthsWithReceipts(all), [(2026, 4), (2026, 3), (2025, 3)]);
    });
  });
}
