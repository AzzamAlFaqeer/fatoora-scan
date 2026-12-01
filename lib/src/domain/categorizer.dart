import 'models.dart';
import 'text_normalizer.dart';

/// A guess with the evidence behind it.
class CategoryGuess {
  const CategoryGuess(this.category, this.score, this.matched);

  final ExpenseCategory category;

  /// 0 means "no keyword matched": the category is [ExpenseCategory.other].
  final int score;
  final List<String> matched;
}

/// Keyword classifier for expense categories. It runs on the phone, needs no
/// network and is deliberately simple: a transparent keyword table, merchant
/// words weigh more than item words, and a per-merchant override learned from
/// the user's own corrections wins over everything.
class Categorizer {
  Categorizer({Map<String, ExpenseCategory>? learned})
      : _learned = learned ?? <String, ExpenseCategory>{};

  final Map<String, ExpenseCategory> _learned;

  static const merchantWeight = 3;
  static const itemWeight = 1;

  /// Keywords are written in matchKey form (no hamza, ة as ه, ى as ي).
  static const Map<ExpenseCategory, List<String>> keywords = {
    ExpenseCategory.food: [
      'مطعم', 'كافيه', 'قهوه', 'كوفي', 'مقهي', 'برجر', 'بيتزا', 'شاورما',
      'مشويات', 'مندي', 'كبسه', 'حلويات', 'مخبز', 'عصير', 'وجبه', 'دجاج',
      'restaurant', 'cafe', 'coffee', 'burger', 'pizza', 'shawarma', 'grill',
      'bakery', 'juice', 'meal', 'chicken', 'latte', 'sandwich', 'kitchen',
    ],
    ExpenseCategory.groceries: [
      'بقاله', 'سوبرماركت', 'هايبر', 'تموينات', 'اسواق', 'خضار', 'فواكه',
      'supermarket', 'grocery', 'hyper', 'market', 'mart', 'fresh',
    ],
    ExpenseCategory.fuel: [
      'وقود', 'بنزين', 'محطه', 'ديزل', 'fuel', 'petrol', 'gasoline', 'diesel',
      'gas station', 'unleaded',
    ],
    ExpenseCategory.health: [
      'صيدليه', 'دواء', 'مستشفي', 'عياده', 'مستوصف', 'مختبر', 'نظارات',
      'pharmacy', 'clinic', 'hospital', 'medical', 'dental', 'optical', 'lab',
    ],
    ExpenseCategory.transport: [
      'اجره', 'تاكسي', 'مواقف', 'موقف', 'توصيل', 'رحله', 'taxi', 'parking',
      'ride', 'fare', 'toll', 'metro', 'bus',
    ],
    ExpenseCategory.bills: [
      'كهرباء', 'مياه', 'اتصالات', 'انترنت', 'اشتراك', 'جوال', 'electricity',
      'water', 'internet', 'telecom', 'subscription', 'mobile plan', 'utility',
    ],
    ExpenseCategory.shopping: [
      'ملابس', 'ازياء', 'الكترونيات', 'مكتبه', 'عطور', 'اثاث', 'هدايا',
      'fashion', 'clothing', 'electronics', 'store', 'shop', 'books',
      'furniture', 'perfume', 'gift', 'boutique',
    ],
  };

  /// Key used to remember a merchant: name folded and stripped of branch
  /// numbers, so "Fresh Mart #12" and "FRESH MART" are one merchant.
  static String merchantKey(String merchant) => matchKey(merchant)
      .replaceAll(RegExp(r'[^a-z\u0600-\u06FF ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// Remember the user's choice for a merchant.
  void learn(String merchant, ExpenseCategory category) {
    final k = merchantKey(merchant);
    if (k.isNotEmpty) _learned[k] = category;
  }

  ExpenseCategory? learnedFor(String merchant) =>
      _learned[merchantKey(merchant)];

  static bool _word(String text, String kw) {
    if (RegExp(r'^[a-z ]+$').hasMatch(kw)) {
      return RegExp('(?<![a-z])${RegExp.escape(kw)}(?![a-z])').hasMatch(text);
    }
    return text.contains(kw);
  }

  CategoryGuess guess(String merchant, List<LineItem> items) {
    final learned = learnedFor(merchant);
    if (learned != null) return CategoryGuess(learned, 1000, const ['learned']);

    final m = matchKey(merchant);
    final names = items.map((i) => matchKey(i.name)).toList();
    final scores = <ExpenseCategory, int>{};
    final matched = <ExpenseCategory, List<String>>{};
    keywords.forEach((cat, kws) {
      for (final kw in kws) {
        var s = 0;
        if (_word(m, kw)) s += merchantWeight;
        for (final n in names) {
          if (_word(n, kw)) s += itemWeight;
        }
        if (s > 0) {
          scores[cat] = (scores[cat] ?? 0) + s;
          (matched[cat] ??= []).add(kw);
        }
      }
    });
    if (scores.isEmpty) return const CategoryGuess(ExpenseCategory.other, 0, []);
    // Highest score wins; on a tie the enum order decides, which is stable.
    ExpenseCategory best = scores.keys.first;
    for (final c in ExpenseCategory.values) {
      if ((scores[c] ?? 0) > (scores[best] ?? 0)) best = c;
    }
    return CategoryGuess(best, scores[best]!, matched[best]!);
  }
}
