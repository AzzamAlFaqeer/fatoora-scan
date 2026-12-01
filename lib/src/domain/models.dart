import 'dart:convert';

enum ExpenseCategory {
  food,
  groceries,
  fuel,
  health,
  transport,
  bills,
  shopping,
  other;

  static ExpenseCategory fromName(String? n) => ExpenseCategory.values
      .firstWhere((c) => c.name == n, orElse: () => ExpenseCategory.other);
}

/// Things the parser could not confirm. The review screen shows each one so
/// the user checks the number instead of trusting it.
enum ReviewFlag {
  merchantMissing,
  dateMissing,
  totalMissing,
  totalsMismatch,
  itemsMismatch,
  vatEstimated,
  vatNumberInvalid;

  static ReviewFlag? fromName(String n) {
    for (final f in ReviewFlag.values) {
      if (f.name == n) return f;
    }
    return null;
  }
}

class LineItem {
  const LineItem({required this.name, this.quantity = 1, required this.total});

  final String name;
  final int quantity;

  /// Line total in halalas, as printed.
  final int total;

  Map<String, Object?> toJson() =>
      {'name': name, 'qty': quantity, 'total': total};

  factory LineItem.fromJson(Map<String, Object?> j) => LineItem(
        name: j['name'] as String,
        quantity: (j['qty'] as num?)?.toInt() ?? 1,
        total: (j['total'] as num).toInt(),
      );

  @override
  bool operator ==(Object other) =>
      other is LineItem &&
      other.name == name &&
      other.quantity == quantity &&
      other.total == total;

  @override
  int get hashCode => Object.hash(name, quantity, total);
}

class Receipt {
  const Receipt({
    this.id,
    required this.merchant,
    required this.date,
    required this.category,
    this.items = const [],
    required this.subtotal,
    required this.vat,
    required this.total,
    this.vatNumber,
    this.flags = const {},
    this.rawText = '',
    required this.createdAt,
  });

  final int? id;
  final String merchant;
  final DateTime date;
  final ExpenseCategory category;
  final List<LineItem> items;

  /// Amounts in halalas.
  final int subtotal;
  final int vat;
  final int total;
  final String? vatNumber;
  final Set<ReviewFlag> flags;
  final String rawText;
  final DateTime createdAt;

  Receipt copyWith({
    int? id,
    String? merchant,
    DateTime? date,
    ExpenseCategory? category,
    List<LineItem>? items,
    int? subtotal,
    int? vat,
    int? total,
    String? vatNumber,
    Set<ReviewFlag>? flags,
  }) =>
      Receipt(
        id: id ?? this.id,
        merchant: merchant ?? this.merchant,
        date: date ?? this.date,
        category: category ?? this.category,
        items: items ?? this.items,
        subtotal: subtotal ?? this.subtotal,
        vat: vat ?? this.vat,
        total: total ?? this.total,
        vatNumber: vatNumber ?? this.vatNumber,
        flags: flags ?? this.flags,
        rawText: rawText,
        createdAt: createdAt,
      );

  String itemsJson() => jsonEncode(items.map((i) => i.toJson()).toList());

  static List<LineItem> itemsFromJson(String s) => (jsonDecode(s) as List)
      .map((e) => LineItem.fromJson((e as Map).cast<String, Object?>()))
      .toList();
}

/// "yyyy-MM-dd" without a time zone: a receipt date is a calendar day.
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
