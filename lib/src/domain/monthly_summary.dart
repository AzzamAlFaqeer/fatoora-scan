import 'models.dart';

class MonthSummary {
  MonthSummary({
    required this.year,
    required this.month,
    required this.count,
    required this.subtotal,
    required this.vat,
    required this.total,
    required this.byCategory,
  });

  final int year;
  final int month;
  final int count;
  final int subtotal;
  final int vat;
  final int total;

  /// Total (VAT included) per category, halalas. Only categories with spending.
  final Map<ExpenseCategory, int> byCategory;

  /// Categories ordered by amount, largest first.
  List<MapEntry<ExpenseCategory, int>> get ranked =>
      byCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
}

/// Purchases and sales count positive, refunds negative, so the totals are the
/// month's net spending and net VAT.
MonthSummary summarize(List<Receipt> all, int year, int month) {
  var count = 0, sub = 0, vat = 0, total = 0;
  final by = <ExpenseCategory, int>{};
  for (final r in all) {
    if (r.date.year != year || r.date.month != month) continue;
    final sign = r.type == ReceiptType.refund ? -1 : 1;
    count++;
    sub += sign * r.subtotal;
    vat += sign * r.vat;
    total += sign * r.total;
    by[r.category] = (by[r.category] ?? 0) + sign * r.total;
  }
  return MonthSummary(
      year: year,
      month: month,
      count: count,
      subtotal: sub,
      vat: vat,
      total: total,
      byCategory: by);
}

/// Months that have at least one receipt, newest first, as (year, month).
List<(int, int)> monthsWithReceipts(List<Receipt> all) {
  final set = <(int, int)>{for (final r in all) (r.date.year, r.date.month)};
  final list = set.toList()
    ..sort((a, b) => b.$1 != a.$1 ? b.$1.compareTo(a.$1) : b.$2.compareTo(a.$2));
  return list;
}
