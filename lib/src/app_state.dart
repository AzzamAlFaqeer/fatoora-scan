import 'package:flutter/foundation.dart';

import 'data/receipt_store.dart';
import 'data/samples.dart';
import 'domain/categorizer.dart';
import 'domain/csv_export.dart';
import 'domain/models.dart';
import 'domain/receipt_parser.dart';
import 'ocr/ocr_engine.dart';
import 'photo_store.dart';
import 'platform.dart';
import 'ui/strings.dart';

/// A scanned receipt not yet saved, with the category the app suggested (so
/// the review screen can tell whether the user changed it).
class Draft {
  Draft(this.receipt, this.suggested);
  final Receipt receipt;
  final ExpenseCategory suggested;
}

class AppState extends ChangeNotifier {
  AppState({
    required this.store,
    required this.ocr,
    this.pickImage = pickReceiptImage,
    this.exportCsv = shareCsv,
    this.showSample = false,
    ReceiptParser? parser,
    DateTime Function()? now,
  })  : _parser = parser ?? ReceiptParser(now: now),
        _now = now ?? DateTime.now;

  final ReceiptStore store;
  final OcrEngine ocr;

  /// Camera/gallery and CSV sharing are injected so tests need no plugins.
  final Future<String?> Function({required bool camera}) pickImage;
  final Future<void> Function(String filename, String csv) exportCsv;
  /// The built-in sample receipt is a test and screenshot aid. Real builds
  /// leave it off, so scanning always means a photo or the gallery.
  final bool showSample;
  final ReceiptParser _parser;
  final DateTime Function() _now;

  final Categorizer categorizer = Categorizer();
  List<Receipt> receipts = const [];
  bool arabic = true;
  bool loaded = false;

  Strings get s => Strings(arabic);

  Future<void> load() async {
    final learned = await store.learnedCategories();
    learned.forEach((k, v) => categorizer.learn(k, v));
    receipts = await store.all();
    arabic = (await store.getSetting('lang') ?? 'ar') == 'ar';
    loaded = true;
    notifyListeners();
  }

  Future<void> setArabic(bool v) async {
    arabic = v;
    notifyListeners();
    await store.setSetting('lang', v ? 'ar' : 'en');
  }

  /// Reads the image with OCR and parses it. Nothing is saved yet; the photo
  /// path stays on the draft and is copied into private storage on save.
  Future<Draft> scan(String imagePath) async {
    final text = await ocr.recognize(imagePath);
    return draftFromText(text, photoPath: imagePath);
  }

  int _sampleIndex = 0;

  /// The next built-in synthetic receipt, parsed like a scanned one (no OCR
  /// involved). Lets people try the app without a receipt at hand.
  Draft nextSampleDraft() {
    final sample = allSamples[_sampleIndex++ % allSamples.length];
    return draftFromText(sample.text, photoPath: sample.photoAsset);
  }

  Draft draftFromText(String text, {String? photoPath}) {
    final p = _parser.parse(text);
    final merchant = p.merchant ?? '';
    final guess = categorizer.guess(merchant, p.items);
    final now = _now();
    final r = Receipt(
      merchant: merchant,
      date: p.date ?? DateTime(now.year, now.month, now.day),
      category: guess.category,
      items: p.items,
      subtotal: p.subtotal,
      vat: p.vat,
      total: p.total,
      vatNumber: p.vatNumber,
      flags: p.flags,
      rawText: text,
      type: p.type,
      photoPath: photoPath,
      createdAt: now,
    );
    return Draft(r, guess.category);
  }

  /// Saves a reviewed receipt. When the user picked a category other than the
  /// suggestion, the app remembers it for that merchant.
  Future<Receipt> save(Receipt r, {ExpenseCategory? suggested}) async {
    var toSave = r;
    final photo = r.photoPath;
    // A new receipt keeps its photo: copy it from the picker cache into the
    // app's private storage. Sample assets and already-kept photos stay.
    if (r.id == null && photo != null && !photo.startsWith('assets/')) {
      try {
        toSave = r.copyWith(photoPath: await keepReceiptPhoto(photo));
      } catch (_) {
        // A photo that cannot be copied never blocks saving the data.
      }
    }
    final saved = await store.save(toSave);
    if (suggested != null &&
        suggested != r.category &&
        r.merchant.trim().isNotEmpty) {
      categorizer.learn(r.merchant, r.category);
      await store.setLearned(Categorizer.merchantKey(r.merchant), r.category);
    }
    receipts = await store.all();
    notifyListeners();
    return saved;
  }

  Future<void> delete(int id) async {
    final match = receipts.where((r) => r.id == id);
    if (match.isNotEmpty) await deleteReceiptPhoto(match.first.photoPath);
    await store.delete(id);
    receipts = await store.all();
    notifyListeners();
  }

  Future<void> deleteAll() async {
    for (final r in receipts) {
      await deleteReceiptPhoto(r.photoPath);
    }
    await store.deleteAll();
    receipts = const [];
    notifyListeners();
  }

  String csvFor(List<Receipt> list) => receiptsToCsv(
        list,
        categoryLabel: (c) => s.categoryLabel(c),
        typeLabel: (t) => s.typeLabel(t),
        headers: s.csvHeaders,
      );
}
