import 'models.dart';
import 'money.dart';
import 'text_normalizer.dart';

/// What the parser read from the OCR text. Amounts are halalas.
class ParsedReceipt {
  const ParsedReceipt({
    this.merchant,
    this.date,
    this.items = const [],
    required this.subtotal,
    required this.vat,
    required this.total,
    this.vatNumber,
    this.flags = const {},
    this.type = ReceiptType.purchase,
  });

  final String? merchant;
  final DateTime? date;
  final List<LineItem> items;
  final int subtotal;
  final int vat;
  final int total;
  final String? vatNumber;
  final Set<ReviewFlag> flags;

  /// Refund invoices are detected from keywords (مرتجع, refund, ...); anything
  /// else defaults to purchase and the user can change it in the review.
  final ReceiptType type;
}

enum _Kind { subtotal, vat, total, none }

class _Amount {
  _Amount(this.value, this.start, this.end, this.integerOnly);
  final int value;
  final int start;
  final int end;
  final bool integerOnly;
}

/// Rule-based parser for Arabic and English receipts (Saudi VAT 15%).
///
/// It does not "understand" the receipt. It reads labelled amounts, checks that
/// subtotal + VAT = total and VAT = 15% of subtotal, and raises a [ReviewFlag]
/// whenever the numbers disagree or a value had to be estimated.
class ReceiptParser {
  ReceiptParser({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  static final _amountRe = RegExp(
      r'(?<![\d.,A-WYZa-wyz\u0600-\u06FF])(\d{1,3}(?:,\d{3})+|\d+)(?:[.,](\d{1,2}))?(?![\dA-WYZa-wyz\u0600-\u06FF])(?![.,]\d)');
  static final _percentRe = RegExp(r'\d+(?:[.,]\d+)?\s*%|%\s*\d+(?:[.,]\d+)?');
  static final _longDigitsRe = RegExp(r'\d{9,}');
  static final _timeRe = RegExp(r'(?<!\d)\d{1,2}:\d{2}(?::\d{2})?(?:\s*[ap]m)?',
      caseSensitive: false);
  static final _dateNumericRe =
      RegExp(r'(?<!\d)\d{1,4}[-/.]\d{1,2}[-/.]\d{1,4}(?!\d)');
  static final _currencyRe = RegExp(
      r'(?:sar|s\.r\.?|sr|ر\.?\s?س\.?|ريال|ريالات|ر\.س)',
      caseSensitive: false);

  static const _subtotalKw = [
    'قبل الضريبه',
    'قبل ضريبه',
    'المجموع قبل',
    'الاجمالي قبل',
    'الخاضع للضريبه',
    'المبلغ الخاضع',
    'subtotal',
    'sub total',
    'sub-total',
    'excl',
    'excluding',
    'exclusive',
    'before vat',
    'before tax',
    'taxable',
  ];
  static const _inclKw = ['شامل', 'incl', 'inclusive', 'with vat', 'including'];
  static const _vatKw = ['ضريبه', 'vat', 'tax', 'taxes'];
  static const _totalKw = [
    'الاجمالي',
    'اجمالي',
    'المجموع',
    'المبلغ المستحق',
    'المبلغ الكلي',
    'المطلوب',
    'total',
    'amount due',
    'balance due',
    'grand',
  ];
  static const _refundKw = [
    'مرتجع',
    'استرجاع',
    'ارجاع',
    'اشعار دائن',
    'إشعار دائن',
    'refund',
    'credit note',
    'return',
  ];

  static const _headerKw = [
    'فاتوره',
    'invoice',
    'receipt',
    'هاتف',
    'تلفون',
    'جوال',
    'tel',
    'phone',
    'التاريخ',
    'date',
    'الوقت',
    'time',
    'كاشير',
    'cashier',
    'فرع',
    'branch',
    'عنوان',
    'address',
    'رقم',
    'number',
    'no.',
    'vat',
    'ضريبه',
    'ضريبي',
    'سجل',
    'طاوله',
    'table',
    'شكرا',
    'thank',
    'www',
    'http',
    '.com',
    'العميل',
    'customer',
    'الدفع',
    'payment',
    'نقدي',
    'cash',
    'visa',
    'mada',
    'مدي',
    'بطاقه',
    'card',
    'change',
    'الباقي',
    'المتبقي',
    'المدفوع',
    'total',
    'المجموع',
    'الاجمالي',
    'اجمالي',
  ];

  static final _latinStart = RegExp(r'^[a-z]');
  static final _kwCache = <String, RegExp>{};

  /// Latin keywords match whole words only ("tel" must not match "hotel",
  /// "tax" must not match "taxi"); Arabic keywords match as substrings so that
  /// prefixes such as "ال" and "لل" still work.
  static bool _has(String key, List<String> kws) {
    for (final kw in kws) {
      if (_latinStart.hasMatch(kw) || kw.startsWith('.')) {
        final re = _kwCache.putIfAbsent(
            kw, () => RegExp('(?<![a-z])${RegExp.escape(kw)}(?![a-z])'));
        if (re.hasMatch(key)) return true;
      } else if (key.contains(kw)) {
        return true;
      }
    }
    return false;
  }

  _Kind _kindOf(String key) {
    final hasSub = _has(key, _subtotalKw);
    final hasVat = _has(key, _vatKw);
    final hasTotal = _has(key, _totalKw);
    final incl = _has(key, _inclKw);
    if (hasSub) return _Kind.subtotal;
    if (hasTotal && (incl || !hasVat)) return _Kind.total;
    if (hasVat) return _Kind.vat;
    return _Kind.none;
  }

  /// A line with dates, times, percentages, long digit runs and currency words
  /// removed, so that only amounts remain as numbers.
  String _clean(String line) {
    var s = line;
    s = s.replaceAll(_dateNumericRe, ' ');
    s = s.replaceAll(_timeRe, ' ');
    s = s.replaceAll(_percentRe, ' ');
    s = s.replaceAll(_longDigitsRe, ' ');
    s = s.replaceAll(_currencyRe, ' ');
    return s;
  }

  List<_Amount> _amounts(String clean) {
    final out = <_Amount>[];
    for (final m in _amountRe.allMatches(clean)) {
      final v = parseHalalas(m.group(0)!);
      if (v == null) continue;
      out.add(_Amount(v, m.start, m.end, m.group(2) == null));
    }
    return out;
  }

  ParsedReceipt parse(String rawText) {
    final lines = normalizeDigits(rawText)
        .split(RegExp(r'[\r\n]+'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    final keys = lines.map(matchKey).toList();
    final clean = lines.map(_clean).toList();
    // A line that holds a date ("12 Mar 2026") is not an item or an amount.
    for (var i = 0; i < lines.length; i++) {
      if (_dateInLine(lines[i]) != null) clean[i] = '';
    }
    final flags = <ReviewFlag>{};

    // --- labelled amounts -------------------------------------------------
    int? sub, vat;
    final totals = <int>[];
    int firstSummary = lines.length;
    for (var i = 0; i < lines.length; i++) {
      final kind = _kindOf(keys[i]);
      if (kind == _Kind.none) continue;
      final amounts = _amounts(clean[i]);
      int? value = amounts.isEmpty ? null : amounts.last.value;
      if (value == null && i + 1 < lines.length) {
        // Label and amount sometimes land on separate lines.
        final next = _amounts(clean[i + 1]);
        if (next.isNotEmpty && letterCount(clean[i + 1]) < 2) {
          value = next.last.value;
        }
      }
      if (value == null) continue;
      if (i < firstSummary) firstSummary = i;
      switch (kind) {
        case _Kind.subtotal:
          sub ??= value;
        case _Kind.vat:
          vat ??= value;
        case _Kind.total:
          totals.add(value);
        case _Kind.none:
          break;
      }
    }

    // --- reconcile --------------------------------------------------------
    int total;
    if (totals.isNotEmpty) {
      totals.sort();
      total = totals.last;
      if (sub == null && vat != null) {
        for (final c in totals.reversed.skip(1)) {
          if ((c + vat - total).abs() <= 1) {
            sub = c;
            break;
          }
        }
      }
    } else if (sub != null && vat != null) {
      total = sub + vat;
    } else if (sub != null) {
      total = sub + vatOfExclusive(sub);
      flags.add(ReviewFlag.totalMissing);
    } else {
      final all = <int>[];
      for (final c in clean) {
        all.addAll(_amounts(c).map((a) => a.value));
      }
      all.sort();
      total = all.isEmpty ? 0 : all.last;
      flags.add(ReviewFlag.totalMissing);
    }

    if (vat != null && sub != null) {
      if ((sub + vat - total).abs() > 1 ||
          (vatOfExclusive(sub) - vat).abs() > 2) {
        flags.add(ReviewFlag.totalsMismatch);
        // OCR often drops a decimal point ("12.00" read as "1200"). When two of
        // the three numbers agree, take the third from them. The flag stays,
        // so the user still sees that a value was corrected.
        if (_fits(sub, total - sub)) {
          vat = total - sub;
        } else if (total - vat >= 0 && _fits(total - vat, vat)) {
          sub = total - vat;
        }
      }
    } else if (vat != null) {
      sub = total - vat;
      if (sub < 0 || (vatOfExclusive(sub) - vat).abs() > 2) {
        flags.add(ReviewFlag.totalsMismatch);
      }
    } else if (sub != null) {
      vat = total - sub;
      if (vat < 0 || (vatOfExclusive(sub) - vat).abs() > 2) {
        flags.add(ReviewFlag.totalsMismatch);
      }
    } else {
      vat = vatOfInclusive(total);
      sub = total - vat;
      if (total > 0) flags.add(ReviewFlag.vatEstimated);
    }

    // --- items ------------------------------------------------------------
    final items = _items(lines, keys, clean, firstSummary);
    if (items.isNotEmpty) {
      final sum = items.fold<int>(0, (a, b) => a + b.total);
      if ((sum - sub).abs() > 2 && (sum - total).abs() > 2) {
        flags.add(ReviewFlag.itemsMismatch);
      }
    }

    // --- merchant, date, VAT number ---------------------------------------
    final merchant = _merchant(lines, keys);
    if (merchant == null) flags.add(ReviewFlag.merchantMissing);
    final date = _date(lines);
    if (date == null) flags.add(ReviewFlag.dateMissing);
    final vatNo = _vatNumber(lines, keys);
    String? vatNumber;
    if (vatNo != null) {
      vatNumber = vatNo;
      if (!RegExp(r'^3\d{13}3$').hasMatch(vatNo)) {
        flags.add(ReviewFlag.vatNumberInvalid);
      }
    }

    final type = clean.any((c) => _has(c.toLowerCase(), _refundKw))
        ? ReceiptType.refund
        : ReceiptType.purchase;
    return ParsedReceipt(
      merchant: merchant,
      type: type,
      date: date,
      items: items,
      subtotal: sub,
      vat: vat,
      total: total,
      vatNumber: vatNumber,
      flags: flags,
    );
  }

  /// True when [vat] is 15% of [sub], give or take rounding.
  static bool _fits(int sub, int vat) =>
      vat >= 0 && (vatOfExclusive(sub) - vat).abs() <= 2;

  // ---------------------------------------------------------------- items --

  List<LineItem> _items(
      List<String> lines, List<String> keys, List<String> clean, int end) {
    final out = <LineItem>[];
    String? pendingName;
    for (var i = 0; i < end; i++) {
      final key = keys[i];
      if (_has(key, _headerKw)) {
        pendingName = null;
        continue;
      }
      final amounts = _amounts(clean[i]);
      final name = _itemName(clean[i], amounts);
      if (amounts.isEmpty) {
        pendingName = name;
        continue;
      }
      final String? itemName = name ?? pendingName;
      pendingName = null;
      if (itemName == null) continue;

      final total = amounts.last.value;
      var qty = 1;
      final qtyFirst =
          RegExp(r'(?<!\d)(\d{1,3})\s*[xX×*]\s*\d').firstMatch(clean[i]);
      final qtyAfterPrice = RegExp(r'\d\s*[xX×*]\s*(\d{1,3})(?![\d.,])')
          .firstMatch(clean[i]);
      final qtyAfterMark =
          RegExp(r'(?<![\d\s])\s*[xX×*]\s*(\d{1,3})(?![\d.,])')
              .firstMatch(clean[i]);
      if (qtyFirst != null) {
        qty = int.parse(qtyFirst.group(1)!);
      } else if (qtyAfterPrice != null && amounts.length >= 2) {
        qty = int.parse(qtyAfterPrice.group(1)!);
      } else if (qtyAfterMark != null && amounts.length >= 2) {
        qty = int.parse(qtyAfterMark.group(1)!);
      } else if (amounts.length >= 3 &&
          amounts[0].value == 0 &&
          amounts[0].integerOnly &&
          amounts[1].integerOnly &&
          amounts[1].value >= 100 &&
          amounts[1].value <= 9900) {
        // Tesseract often reads the multiplication sign as "0" or "O".
        qty = amounts[1].value ~/ 100;
      } else if (amounts.length >= 3 &&
          amounts[0].integerOnly &&
          amounts[0].value ~/ 100 > 0 &&
          amounts[0].value ~/ 100 <= 99 &&
          (amounts[0].value ~/ 100) * amounts[1].value == amounts[2].value) {
        qty = amounts[0].value ~/ 100;
      }
      if (qty < 1) qty = 1;
      out.add(LineItem(name: itemName, quantity: qty, total: total));
    }
    return out;
  }

  /// The words of an item line with numbers and quantity marks removed.
  String? _itemName(String clean, List<_Amount> amounts) {
    var s = clean;
    for (final a in amounts.reversed) {
      s = s.replaceRange(a.start, a.end, ' ');
    }
    s = s.replaceAll(RegExp(r'(?<![A-Za-z])[x×*](?![A-Za-z])'), ' ');
    s = s.replaceAll(RegExp(r'^[\s\-:.*=)(\[\]]+|[\s\-:.*=)(\[\]]+$'), '');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (letterCount(s) < 2) return null;
    return s;
  }

  // ------------------------------------------------------------- merchant --

  String? _merchant(List<String> lines, List<String> keys) {
    for (var i = 0; i < lines.length && i < 6; i++) {
      if (_has(keys[i], _headerKw)) continue;
      var s = lines[i].replaceAll(RegExp(r'[*=_#~|]+'), ' ');
      s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
      final digits = RegExp(r'\d').allMatches(s).length;
      if (letterCount(s) < 2 || digits > letterCount(s)) continue;
      return s;
    }
    return null;
  }

  // ----------------------------------------------------------------- date --

  static const _monthNames = <String, int>{
    'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
    'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
    'يناير': 1, 'فبراير': 2, 'مارس': 3, 'ابريل': 4, 'مايو': 5, 'يونيو': 6,
    'يوليو': 7, 'اغسطس': 8, 'سبتمبر': 9, 'اكتوبر': 10, 'نوفمبر': 11,
    'ديسمبر': 12,
  };

  DateTime? _valid(int y, int m, int d) {
    final maxYear = _now().year + 1;
    if (y < 2000 || y > maxYear) return null; // 14xx Hijri years land here
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    final dt = DateTime(y, m, d);
    if (dt.month != m || dt.day != d) return null;
    return dt;
  }

  static final _yFirst =
      RegExp(r'(?<!\d)(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})(?!\d)');
  static final _yLast =
      RegExp(r'(?<!\d)(\d{1,2})[-/.](\d{1,2})[-/.](\d{4})(?!\d)');
  static final _yShort =
      RegExp(r'(?<!\d)(\d{1,2})[-/.](\d{1,2})[-/.](\d{2})(?!\d)');
  static final _named =
      RegExp(r'(?<!\d)(\d{1,2})\s+([^\s\d]{3,9})\.?,?\s+(\d{4})(?!\d)');

  /// A date written out in [line] (separators present), or null.
  DateTime? _dateInLine(String line) {
    var m = _yFirst.firstMatch(line);
    if (m != null) {
      final d = _valid(int.parse(m.group(1)!), int.parse(m.group(2)!),
          int.parse(m.group(3)!));
      if (d != null) return d;
    }
    m = _yLast.firstMatch(line);
    if (m != null) {
      final a = int.parse(m.group(1)!), b = int.parse(m.group(2)!);
      final y = int.parse(m.group(3)!);
      // Day first (Saudi/UK) unless the middle number cannot be a month.
      final d = b > 12 && a <= 12 ? _valid(y, a, b) : _valid(y, b, a);
      if (d != null) return d;
    }
    m = _yShort.firstMatch(line);
    if (m != null) {
      final a = int.parse(m.group(1)!), b = int.parse(m.group(2)!);
      final y = 2000 + int.parse(m.group(3)!);
      final d = b > 12 && a <= 12 ? _valid(y, a, b) : _valid(y, b, a);
      if (d != null) return d;
    }
    m = _named.firstMatch(matchKey(line));
    if (m != null) {
      final name = m.group(2)!;
      final month = _monthNames[name] ??
          (name.length >= 3 ? _monthNames[name.substring(0, 3)] : null);
      if (month != null) {
        final d = _valid(int.parse(m.group(3)!), month, int.parse(m.group(1)!));
        if (d != null) return d;
      }
    }
    return null;
  }

  /// Dates whose separators Tesseract dropped or read as "0" on a line that
  /// carries a date label: "2026/03/15" -> "2026003015", "12/04/2026" ->
  /// "1200402026". Only digits that form a valid date are accepted.
  DateTime? _compactDateInLine(String line) {
    final k = matchKey(line);
    final labelled =
        k.contains('تاريخ') || RegExp(r'(?<![a-z])date(?![a-z])').hasMatch(k);
    if (!labelled) return null;
    for (final (re, order) in [
      (RegExp(r'(?<!\d)(\d{4})0(\d{2})0(\d{2})(?!\d)'), 'ymd'),
      (RegExp(r'(?<!\d)(\d{2})0(\d{2})0(\d{4})(?!\d)'), 'dmy'),
      (RegExp(r'(?<!\d)(\d{4})(\d{2})(\d{2})(?!\d)'), 'ymd'),
    ]) {
      final m = re.firstMatch(line);
      if (m == null) continue;
      final a = int.parse(m.group(1)!), b = int.parse(m.group(2)!);
      final c = int.parse(m.group(3)!);
      final d = order == 'ymd' ? _valid(a, b, c) : _valid(c, b, a);
      if (d != null) return d;
    }
    return null;
  }

  DateTime? _date(List<String> lines) {
    for (final line in lines) {
      final d = _dateInLine(line);
      if (d != null) return d;
    }
    for (final line in lines) {
      final d = _compactDateInLine(line);
      if (d != null) return d;
    }
    return null;
  }

  // ------------------------------------------------------------ VAT number --

  String? _vatNumber(List<String> lines, List<String> keys) {
    final re = RegExp(r'(?<!\d)\d{15}(?!\d)');
    String? fallback;
    for (var i = 0; i < lines.length; i++) {
      final m =
          re.firstMatch(lines[i].replaceAll(RegExp(r'(?<=\d)[ -](?=\d)'), ''));
      if (m == null) continue;
      final v = m.group(0)!;
      final labelled = keys[i].contains('ضريبي') ||
          keys[i].contains('vat') ||
          keys[i].contains('trn') ||
          keys[i].contains('tax');
      if (labelled) return v;
      if (RegExp(r'^3\d{13}3$').hasMatch(v)) fallback ??= v;
    }
    return fallback;
  }
}
