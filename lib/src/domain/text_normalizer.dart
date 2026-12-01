/// Text clean-up shared by the parser and the categorizer.
///
/// OCR output for Arabic receipts mixes Arabic-Indic digits, Western digits,
/// bidi control characters and several spellings of the same letter. Nothing
/// here guesses: it only maps characters that mean the same thing.
library;

const _arabicIndic = '٠١٢٣٤٥٦٧٨٩';
const _persianIndic = '۰۱۲۳۴۵۶۷۸۹';

/// Replaces Arabic-Indic and Persian digits with Western digits and the Arabic
/// decimal/thousands separators with '.' and ','. Removes bidi marks.
String normalizeDigits(String input) {
  final b = StringBuffer();
  for (final r in input.runes) {
    final c = String.fromCharCode(r);
    final a = _arabicIndic.indexOf(c);
    final p = _persianIndic.indexOf(c);
    if (a >= 0) {
      b.write(a);
    } else if (p >= 0) {
      b.write(p);
    } else if (c == '٫') {
      b.write('.');
    } else if (c == '٬') {
      b.write(',');
    } else if (_isBidiControl(r)) {
      continue;
    } else {
      b.write(c);
    }
  }
  return b.toString();
}

bool _isBidiControl(int r) =>
    r == 0x200E ||
    r == 0x200F ||
    r == 0x202A ||
    r == 0x202B ||
    r == 0x202C ||
    r == 0x202D ||
    r == 0x202E ||
    r == 0x2066 ||
    r == 0x2067 ||
    r == 0x2068 ||
    r == 0x2069 ||
    r == 0x061C;

/// A comparison key: lower case, no diacritics or tatweel, alef/yaa/taa
/// marbuta variants folded, runs of spaces collapsed. Used to match keywords
/// such as "الإجمالي" and "الاجمالي" to each other.
String matchKey(String input) {
  var s = normalizeDigits(input).toLowerCase();
  s = s.replaceAll(RegExp('[\u064B-\u065F\u0670\u0640]'), '');
  s = s
      .replaceAll(RegExp('[أإآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي');
  return s.replaceAll(RegExp(r'\s+'), ' ').trim();
}

final RegExp _letters = RegExp(r'[A-Za-z\u0600-\u06FF]');

/// Number of Latin or Arabic letters in [s].
int letterCount(String s) => _letters.allMatches(s).length;
