// Parser tests on REAL Tesseract output. The fixtures in test/fixtures/ocr were
// produced by tool/ocr_eval.sh: synthetic receipt images (clean and "photo"
// versions with blur, noise and rotation) read by desktop Tesseract 4 with the
// same ara+eng data the app bundles. They contain genuine OCR mistakes, such as
// dropped date separators, a decimal point lost from "12.00" and a swapped
// line. The tests state what the parser gets right and which mistakes it
// can only flag.
//
// This is not a measurement of accuracy on real receipts: the images are
// synthetic and rendered cleanly.
import 'dart:io';

import 'package:fatoora_scan/src/domain/models.dart';
import 'package:fatoora_scan/src/domain/receipt_parser.dart';
import 'package:flutter_test/flutter_test.dart';

ParsedReceipt read(String name) => ReceiptParser(now: () => DateTime(2026, 6, 1))
    .parse(File('test/fixtures/ocr/$name.txt').readAsStringSync());

class Truth {
  const Truth(this.merchant, this.date, this.vatNumber, this.sub, this.vat,
      this.total, this.flags, this.itemCount);
  final String merchant;
  final DateTime date;
  final String? vatNumber;
  final int sub, vat, total;
  final Set<ReviewFlag> flags;
  final int itemCount;
}

final truth = <String, Truth>{
  'cafe-ar': Truth('مقهى النخيل الذهبي', DateTime(2026, 3, 15), '300123456700003',
      6000, 900, 6900, {}, 3),
  'cafe-ar-photo': Truth('مقهى النخيل الذهبي', DateTime(2026, 3, 15),
      '300123456700003', 6000, 900, 6900, {}, 3),
  // The clean render lost "24.50" -> "250" and "12.00" -> "1200".
  'grocery-ar': Truth('بقالة الواحة', DateTime(2026, 4, 12), '300222333400003',
      8000, 1200, 9200, {ReviewFlag.totalsMismatch, ReviewFlag.itemsMismatch}, 4),
  'grocery-ar-photo': Truth('بقالة الواحة', DateTime(2026, 4, 12),
      '300222333400003', 8000, 1200, 9200, {}, 4),
  'market-en': Truth('FRESH BASKET MARKET', DateTime(2026, 4, 2), '300987654300003',
      17000, 2550, 19550, {}, 5),
  // Tesseract moved "45.00" above "Rice 5kg": that item is lost, so the item
  // sum no longer matches and the parser flags it.
  'market-en-photo': Truth('FRESH BASKET MARKET', DateTime(2026, 4, 2),
      '300987654300003', 17000, 2550, 19550, {ReviewFlag.itemsMismatch}, 4),
  'pharmacy-en': Truth('Green Leaf Pharmacy', DateTime(2026, 3, 12), null, 5000,
      750, 5750, {ReviewFlag.vatEstimated}, 2),
  'pharmacy-en-photo': Truth('Green Leaf Pharmacy', DateTime(2026, 3, 12), null,
      5000, 750, 5750, {ReviewFlag.vatEstimated}, 2),
};

void main() {
  for (final e in truth.entries) {
    test('OCR text of ${e.key}', () {
      final p = read(e.key);
      final t = e.value;
      expect(p.merchant, t.merchant);
      expect(p.date, t.date);
      expect(p.vatNumber, t.vatNumber);
      expect([p.subtotal, p.vat, p.total], [t.sub, t.vat, t.total]);
      expect(p.flags, t.flags);
      expect(p.items.length, t.itemCount);
    });
  }

  test('a wrong number never passes silently: every fixture whose items or '
      'amounts differ from the truth carries a flag', () {
    // Items that were misread (grocery-ar "250", market-en-photo lost line)
    // must be flagged, not accepted.
    expect(read('grocery-ar').flags, isNotEmpty);
    expect(read('market-en-photo').flags, isNotEmpty);
  });

  test('quantity survives the multiplication sign read as "0"', () {
    final p = read('cafe-ar');
    expect(p.items.first.quantity, 2);
  });
}
