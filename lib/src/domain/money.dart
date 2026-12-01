/// Money is kept as whole halalas (1/100 SAR) so that VAT checks never suffer
/// from floating point drift.
library;

/// Parses a normalized number such as "1,234.50", "12.5", "12,50" or "7".
/// Returns halalas, or null when [s] is not a plain amount.
int? parseHalalas(String s) {
  var t = s.trim();
  if (t.isEmpty) return null;
  // "12,50": a comma followed by exactly two digits at the end is a decimal.
  final commaDecimal = RegExp(r'^\d+,\d{2}$');
  if (commaDecimal.hasMatch(t)) t = t.replaceFirst(',', '.');
  t = t.replaceAll(',', '');
  final m = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(t);
  if (m == null) return null;
  final whole = int.parse(m.group(1)!);
  final frac = m.group(2);
  final cents = frac == null ? 0 : int.parse(frac.padRight(2, '0'));
  return whole * 100 + cents;
}

/// "115.00" style plain text (no currency symbol, no grouping), for CSV and
/// editable fields.
String formatPlain(int halalas) {
  final neg = halalas < 0;
  final v = halalas.abs();
  final s = '${v ~/ 100}.${(v % 100).toString().padLeft(2, '0')}';
  return neg ? '-$s' : s;
}

/// VAT rate in Saudi Arabia (15%). Kept as a constant so the assumption is
/// visible and testable.
const int vatPercent = 15;

/// VAT part of a VAT-inclusive [total].
int vatOfInclusive(int total) => (total * vatPercent / (100 + vatPercent)).round();

/// VAT on a VAT-exclusive [subtotal].
int vatOfExclusive(int subtotal) => (subtotal * vatPercent / 100).round();

/// "1,234.50" for display.
String formatMoney(int halalas) {
  final plain = formatPlain(halalas.abs());
  final parts = plain.split('.');
  final whole = parts[0].replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
  return '${halalas < 0 ? '-' : ''}$whole.${parts[1]}';
}
