import 'models.dart';
import 'money.dart';

/// UTF-8 byte order mark: Excel needs it to show Arabic correctly.
const csvBom = '\uFEFF';

/// Protects against spreadsheet formula injection: a merchant name that starts
/// with = + - @ would otherwise run as a formula when the CSV is opened.
String _safe(String s) {
  if (s.isNotEmpty && '=+-@\t\r'.contains(s[0])) return "'$s";
  return s;
}

String _cell(String s) {
  final needsQuote = s.contains(',') ||
      s.contains('"') ||
      s.contains('\n') ||
      s.contains('\r');
  final e = s.replaceAll('"', '""');
  return needsQuote ? '"$e"' : e;
}

/// CSV text (BOM + CRLF rows) for [receipts]. [categoryLabel] translates the
/// category enum into the language the user reads.
String receiptsToCsv(
  List<Receipt> receipts, {
  required String Function(ExpenseCategory) categoryLabel,
  required String Function(ReceiptType) typeLabel,
  List<String>? headers,
}) {
  final head = headers ??
      const [
        'Date',
        'Merchant',
        'Category',
        'Type',
        'Subtotal',
        'VAT',
        'Total',
        'Currency',
        'VAT number',
        'Items',
        'Needs review',
      ];
  final sorted = [...receipts]..sort((a, b) => a.date.compareTo(b.date));
  final b = StringBuffer(csvBom);
  b.write('${head.map(_cell).join(',')}\r\n');
  for (final r in sorted) {
    final items = r.items
        .map((i) =>
            '${i.name}${i.quantity > 1 ? ' x${i.quantity}' : ''} ${formatPlain(i.total)}')
        .join('; ');
    final row = <String>[
      dayKey(r.date),
      _safe(r.merchant),
      _safe(categoryLabel(r.category)),
      _safe(typeLabel(r.type)),
      formatPlain(r.subtotal),
      formatPlain(r.vat),
      formatPlain(r.total),
      'SAR',
      r.vatNumber ?? '',
      _safe(items),
      r.flags.isEmpty ? '' : r.flags.map((f) => f.name).join(' '),
    ];
    b.write('${row.map(_cell).join(',')}\r\n');
  }
  return b.toString();
}
