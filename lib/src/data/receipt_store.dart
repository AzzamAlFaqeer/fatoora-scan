import '../domain/models.dart';

/// Where receipts live. All data stays on the device.
abstract class ReceiptStore {
  /// Newest receipt date first.
  Future<List<Receipt>> all();

  /// Inserts when [r.id] is null, otherwise updates. Returns the stored copy.
  Future<Receipt> save(Receipt r);

  Future<void> delete(int id);

  /// Removes every receipt and every learned merchant category.
  Future<void> deleteAll();

  /// merchantKey -> category the user chose for that merchant.
  Future<Map<String, ExpenseCategory>> learnedCategories();
  Future<void> setLearned(String merchantKey, ExpenseCategory category);

  Future<String?> getSetting(String key);
  Future<void> setSetting(String key, String value);
}

int _byDateDesc(Receipt a, Receipt b) {
  final c = b.date.compareTo(a.date);
  return c != 0 ? c : (b.id ?? 0).compareTo(a.id ?? 0);
}

/// Used in tests and in the web demo (no database on the web).
class MemoryReceiptStore implements ReceiptStore {
  final Map<int, Receipt> _rows = {};
  final Map<String, ExpenseCategory> _learned = {};
  final Map<String, String> _settings = {};
  int _next = 1;

  @override
  Future<List<Receipt>> all() async => _rows.values.toList()..sort(_byDateDesc);

  @override
  Future<Receipt> save(Receipt r) async {
    final id = r.id ?? _next++;
    final saved = r.copyWith(id: id);
    _rows[id] = saved;
    return saved;
  }

  @override
  Future<void> delete(int id) async => _rows.remove(id);

  @override
  Future<void> deleteAll() async {
    _rows.clear();
    _learned.clear();
  }

  @override
  Future<Map<String, ExpenseCategory>> learnedCategories() async =>
      Map.of(_learned);

  @override
  Future<void> setLearned(String merchantKey, ExpenseCategory category) async =>
      _learned[merchantKey] = category;

  @override
  Future<String?> getSetting(String key) async => _settings[key];

  @override
  Future<void> setSetting(String key, String value) async =>
      _settings[key] = value;
}
