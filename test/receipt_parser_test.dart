import 'package:fatoora_scan/src/data/samples.dart';
import 'package:fatoora_scan/src/domain/models.dart';
import 'package:fatoora_scan/src/domain/receipt_parser.dart';
import 'package:flutter_test/flutter_test.dart';

ReceiptParser parser() => ReceiptParser(now: () => DateTime(2026, 6, 1));

void main() {
  group('invoice type', () {
    test('refund keywords mark the receipt as a refund', () {
      expect(parser().parse('مرتجع مبيعات\nالإجمالي 50.00').type,
          ReceiptType.refund);
      expect(parser().parse('SALES RETURN\nTotal 50.00').type,
          ReceiptType.refund);
      expect(parser().parse('إشعار دائن\nTotal 50.00').type,
          ReceiptType.refund);
    });
    test('a normal receipt is a purchase', () {
      expect(parser().parse(sampleMarketEn.text).type, ReceiptType.purchase);
      expect(parser().parse(sampleCafeAr.text).type, ReceiptType.purchase);
    });
  });

  group('Arabic cafe receipt (Arabic-Indic digits)', () {
    final p = parser().parse(sampleCafeAr.text);
    test('merchant, date, VAT number', () {
      expect(p.merchant, 'مقهى النخيل الذهبي');
      expect(p.date, DateTime(2026, 3, 15));
      expect(p.vatNumber, '300123456700003');
    });
    test('amounts reconcile with no flags', () {
      expect(p.subtotal, 6000);
      expect(p.vat, 900);
      expect(p.total, 6900);
      expect(p.flags, isEmpty);
    });
    test('items with quantity', () {
      expect(p.items.length, 3);
      expect(p.items[0], const LineItem(name: 'لاتيه', quantity: 2, total: 3000));
      expect(p.items[1].total, 1200);
    });
  });

  group('English supermarket receipt', () {
    final p = parser().parse(sampleMarketEn.text);
    test('fields', () {
      expect(p.merchant, 'FRESH BASKET MARKET');
      expect(p.date, DateTime(2026, 4, 2)); // dd/mm/yyyy
      expect(p.vatNumber, '300987654300003');
      expect([p.subtotal, p.vat, p.total], [17000, 2550, 19550]);
      expect(p.flags, isEmpty);
    });
    test('items', () {
      expect(p.items.map((i) => i.name),
          ['Rice 5kg', 'Milk', 'Eggs tray', 'Dates 1kg', 'Olive oil 1L']);
      expect(p.items[1].quantity, 2);
      expect(p.items[1].total, 1500);
    });
  });

  test('fuel receipt: VAT and total only, subtotal derived and checked', () {
    final p = parser().parse(sampleFuelAr.text);
    expect([p.subtotal, p.vat, p.total], [8000, 1200, 9200]);
    expect(p.date, DateTime(2026, 3, 28));
    expect(p.flags, isEmpty);
  });

  test('total only: VAT is estimated and flagged', () {
    final p = parser().parse(samplePharmacyEn.text);
    expect(p.total, 5750);
    expect(p.vat, 750);
    expect(p.subtotal, 5000);
    expect(p.flags, contains(ReviewFlag.vatEstimated));
    expect(p.date, DateTime(2026, 3, 12));
  });

  group('consistency checks', () {
    test('VAT that is not 15% of subtotal is flagged', () {
      final p = parser().parse('Shop A\nSubtotal 100.00\nVAT 10.00\nTotal 110.00');
      expect(p.flags, contains(ReviewFlag.totalsMismatch));
    });
    test('subtotal + VAT != total is flagged', () {
      final p = parser().parse('Shop A\nSubtotal 100.00\nVAT 15.00\nTotal 120.00');
      expect(p.flags, contains(ReviewFlag.totalsMismatch));
    });
    test('items that do not add up are flagged', () {
      final p = parser().parse(
          'Shop A\nTea 10.00\nCake 20.00\nSubtotal 100.00\nVAT 15.00\nTotal 115.00');
      expect(p.flags, contains(ReviewFlag.itemsMismatch));
    });
    test('rounding differences of one halala are tolerated', () {
      final p = parser().parse('Shop A\nSubtotal 33.33\nVAT 5.00\nTotal 38.33');
      expect(p.flags, isNot(contains(ReviewFlag.totalsMismatch)));
    });
  });

  group('labels', () {
    test('"Total VAT" is VAT, not the total', () {
      final p = parser().parse('Shop A\nTotal VAT 15.00\nTotal 115.00');
      expect(p.vat, 1500);
      expect(p.total, 11500);
      expect(p.subtotal, 10000);
    });
    test('"المجموع" as subtotal and "الإجمالي" as total', () {
      final p = parser().parse('متجر\nالمجموع 200.00\nالضريبة 30.00\nالإجمالي 230.00');
      expect([p.subtotal, p.vat, p.total], [20000, 3000, 23000]);
      expect(p.flags, {ReviewFlag.dateMissing});
    });
    test('amount on the line after its label', () {
      final p = parser().parse('Shop A\nTotal\n115.00\nVAT\n15.00');
      expect(p.total, 11500);
      expect(p.vat, 1500);
    });
    test('a Latin keyword inside a word is not a label (hotel, taxi)', () {
      final p = parser().parse('Hotel Almas\nTaxi transfer 50.00\nTotal 50.00');
      expect(p.merchant, 'Hotel Almas');
      expect(p.items.single.name, 'Taxi transfer');
    });
  });

  group('numbers and dates', () {
    test('thousands separators and comma decimals', () {
      expect(parser().parse('A\nTotal 1,234.50').total, 123450);
      expect(parser().parse('A\nTotal 12,50').total, 1250);
    });
    test('trailing punctuation after an amount', () {
      expect(parser().parse('A\nTotal: 115.00.').total, 11500);
      expect(parser().parse('A\nTotal 115.00,').total, 11500);
    });
    test('Arabic decimal separator', () {
      expect(parser().parse('أ\nالإجمالي ١٢٫٥٠').total, 1250);
    });
    test('15 percent label is not read as an amount', () {
      final p = parser().parse('A\nVAT 15%  15.00\nTotal 115.00');
      expect(p.vat, 1500);
    });
    test('yyyy-mm-dd, mm/dd when the day cannot be a month, 2-digit year', () {
      expect(parser().parse('A\n2026-01-31\nTotal 1.00').date, DateTime(2026, 1, 31));
      expect(parser().parse('A\n03/25/2026\nTotal 1.00').date, DateTime(2026, 3, 25));
      expect(parser().parse('A\n05.02.26\nTotal 1.00').date, DateTime(2026, 2, 5));
    });
    test('Arabic month name', () {
      expect(parser().parse('أ\n٥ مارس ٢٠٢٦\nالإجمالي 1.00').date, DateTime(2026, 3, 5));
    });
    test('Hijri date is not guessed: date missing', () {
      final p = parser().parse('A\n15/09/1447\nTotal 1.00');
      expect(p.date, isNull);
      expect(p.flags, contains(ReviewFlag.dateMissing));
    });
    test('impossible dates are rejected', () {
      expect(parser().parse('A\n31/02/2026\nTotal 1.00').date, isNull);
    });
    test('phone and invoice numbers are not amounts', () {
      final p = parser().parse('Shop A\nTel 0112345678\nInv 20260315001\nTotal 40.00');
      expect(p.total, 4000);
    });
  });

  group('VAT number', () {
    test('invalid shape is kept but flagged', () {
      final p = parser().parse('A\nVAT No: 123456789012345\nTotal 1.00');
      expect(p.vatNumber, '123456789012345');
      expect(p.flags, contains(ReviewFlag.vatNumberInvalid));
    });
    test('absent number is not an error', () {
      final p = parser().parse('A\nTotal 1.00');
      expect(p.vatNumber, isNull);
      expect(p.flags, isNot(contains(ReviewFlag.vatNumberInvalid)));
    });
  });

  group('degraded input', () {
    test('empty text: zero total and review flags, no crash', () {
      final p = parser().parse('');
      expect(p.total, 0);
      expect(p.flags, containsAll([
        ReviewFlag.totalMissing,
        ReviewFlag.merchantMissing,
        ReviewFlag.dateMissing,
      ]));
    });
    test('no labels at all: largest amount is a flagged guess', () {
      final p = parser().parse('Shop A\nTea 10.00\nCake 25.00');
      expect(p.total, 2500);
      expect(p.flags, contains(ReviewFlag.totalMissing));
    });
    test('OCR garbage lines between items are ignored', () {
      final p = parser().parse(
          'Cafe Nour\n~~ |||\nTea 10.00\n.,;\nSubtotal 10.00\nVAT 1.50\nTotal 11.50');
      expect(p.items.single.name, 'Tea');
      expect(p.flags, {ReviewFlag.dateMissing});
    });
    test('item name on one line, amounts on the next', () {
      final p = parser().parse(
          'Cafe Nour\nChicken sandwich\n2 x 15.00   30.00\nSubtotal 30.00\nVAT 4.50\nTotal 34.50');
      expect(p.items.single, const LineItem(name: 'Chicken sandwich', quantity: 2, total: 3000));
    });
  });
}
