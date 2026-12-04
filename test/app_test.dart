import 'package:fatoora_scan/src/app.dart';
import 'package:fatoora_scan/src/app_state.dart';
import 'package:fatoora_scan/src/data/receipt_store.dart';
import 'package:fatoora_scan/src/data/samples.dart';
import 'package:fatoora_scan/src/domain/models.dart';
import 'package:fatoora_scan/src/ocr/ocr_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class Harness {
  Harness({SampleReceipt sample = samplePharmacyEn}) {
    state = AppState(
      store: store,
      ocr: SampleOcrEngine(sample),
      pickImage: ({required bool camera}) async => '/fake/photo.jpg',
      exportCsv: (name, csv) async => exports.add((name, csv)),
      showSample: true,
      now: () => DateTime(2026, 6, 1),
    );
  }
  final store = MemoryReceiptStore();
  late final AppState state;
  final exports = <(String, String)>[];
}

Future<void> boot(WidgetTester t, Harness h) async {
  t.view.physicalSize = const Size(900, 1800);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  await h.state.load();
  await t.pumpWidget(FatooraApp(state: h.state));
  await t.pumpAndSettle();
}

Future<void> scanSample(WidgetTester t) async {
  await t.tap(find.text('مسح فاتورة'));
  await t.pumpAndSettle();
  await t.tap(find.text('جرّب فاتورة تجريبية'));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('empty history explains privacy in Arabic, RTL', (t) async {
    await boot(t, Harness());
    expect(find.text('لا توجد فواتير بعد'), findsOneWidget);
    expect(find.textContaining('دون إرسال أي شيء'), findsOneWidget);
    expect(Directionality.of(t.element(find.text('فاتورة سكان'))), TextDirection.rtl);
  });

  testWidgets('sample receipt: review, save, appears in history', (t) async {
    final h = Harness();
    await boot(t, h);
    await scanSample(t);
    // cafe sample is first: all numbers reconcile, so no warning box
    expect(find.text('مراجعة الفاتورة'), findsOneWidget);
    expect(find.text('راجع هذه النقاط قبل الحفظ'), findsNothing);
    expect(find.widgetWithText(TextFormField, 'مقهى النخيل الذهبي'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '69.00'), findsOneWidget);
    await t.tap(find.text('حفظ'));
    await t.pumpAndSettle();
    expect(find.text('مقهى النخيل الذهبي'), findsOneWidget);
    expect(find.textContaining('69.00'), findsOneWidget);
    final saved = await h.store.all();
    expect(saved.single.category, ExpenseCategory.food);
    expect(saved.single.date, DateTime(2026, 3, 15));
  });

  testWidgets('history filters by invoice type', (t) async {
    final h = Harness();
    await h.store.save(Receipt(
        merchant: 'متجر أ',
        date: DateTime(2026, 3, 1),
        category: ExpenseCategory.food,
        subtotal: 100,
        vat: 15,
        total: 115,
        createdAt: DateTime(2026, 3, 1)));
    await h.store.save(Receipt(
        merchant: 'متجر ب',
        date: DateTime(2026, 3, 2),
        category: ExpenseCategory.food,
        subtotal: 100,
        vat: 15,
        total: 115,
        type: ReceiptType.refund,
        createdAt: DateTime(2026, 3, 2)));
    await boot(t, h);
    expect(find.text('متجر أ'), findsOneWidget);
    expect(find.text('متجر ب'), findsOneWidget);
    await t.tap(find.widgetWithText(ChoiceChip, 'مرتجع'));
    await t.pumpAndSettle();
    expect(find.text('متجر أ'), findsNothing);
    expect(find.text('متجر ب'), findsOneWidget);
    await t.tap(find.widgetWithText(ChoiceChip, 'الكل'));
    await t.pumpAndSettle();
    expect(find.text('متجر أ'), findsOneWidget);
  });

  testWidgets('review offers the invoice type and saves a refund', (t) async {
    final h = Harness();
    await boot(t, h);
    await scanSample(t);
    await t.tap(find.widgetWithText(ChoiceChip, 'مرتجع'));
    await t.pumpAndSettle();
    await t.tap(find.text('حفظ'));
    await t.pumpAndSettle();
    final saved = await h.store.all();
    expect(saved.single.type, ReceiptType.refund);
  });

  testWidgets('photo path: OCR text is parsed and warnings are shown', (t) async {
    final h = Harness(); // pharmacy sample: total only, so VAT is estimated
    await boot(t, h);
    await t.tap(find.text('مسح فاتورة'));
    await t.pumpAndSettle();
    await t.tap(find.text('التقاط صورة'));
    await t.pumpAndSettle();
    expect(find.text('راجع هذه النقاط قبل الحفظ'), findsOneWidget);
    expect(find.textContaining('الضريبة محسوبة'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '7.50'), findsOneWidget);
  });

  testWidgets('cancelled camera does nothing', (t) async {
    final h = Harness();
    final state = AppState(
      store: h.store,
      ocr: SampleOcrEngine(),
      pickImage: ({required bool camera}) async => null,
      exportCsv: (_, _) async {},
      showSample: true,
    );
    await state.load();
    t.view.physicalSize = const Size(900, 1800);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(FatooraApp(state: state));
    await t.pumpAndSettle();
    await t.tap(find.text('مسح فاتورة'));
    await t.pumpAndSettle();
    await t.tap(find.text('التقاط صورة'));
    await t.pumpAndSettle();
    expect(find.text('مراجعة الفاتورة'), findsNothing);
  });

  testWidgets('OCR failure shows a message and no review screen', (t) async {
    final state = AppState(
      store: MemoryReceiptStore(),
      ocr: _FailingOcr(),
      pickImage: ({required bool camera}) async => '/x.jpg',
      exportCsv: (_, _) async {},
      showSample: true,
    );
    await state.load();
    t.view.physicalSize = const Size(900, 1800);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(FatooraApp(state: state));
    await t.pumpAndSettle();
    await t.tap(find.text('مسح فاتورة'));
    await t.pumpAndSettle();
    await t.tap(find.text('التقاط صورة'));
    await t.pumpAndSettle();
    expect(find.textContaining('تعذّرت قراءة الصورة'), findsOneWidget);
    expect(find.text('مراجعة الفاتورة'), findsNothing);
  });

  testWidgets('invalid amount blocks saving', (t) async {
    final h = Harness();
    await boot(t, h);
    await scanSample(t);
    await t.enterText(find.widgetWithText(TextFormField, '69.00'), 'abc');
    await t.tap(find.text('حفظ'));
    await t.pumpAndSettle();
    expect(find.textContaining('أدخل مبلغًا صحيحًا'), findsOneWidget);
    expect(await h.store.all(), isEmpty);
  });

  testWidgets('changing the category teaches the app that merchant', (t) async {
    final h = Harness();
    await boot(t, h);
    await scanSample(t);
    await t.tap(find.text('تسوّق'));
    await t.pumpAndSettle();
    await t.tap(find.text('حفظ'));
    await t.pumpAndSettle();
    expect(h.state.categorizer.learnedFor('مقهى النخيل الذهبي'), ExpenseCategory.shopping);
    expect((await h.store.learnedCategories()).values, [ExpenseCategory.shopping]);
    // next scan of the same merchant is pre-selected as shopping
    final d = h.state.draftFromText(sampleCafeAr.text);
    expect(d.receipt.category, ExpenseCategory.shopping);
  });

  testWidgets('edit a saved receipt and delete it', (t) async {
    final h = Harness();
    await boot(t, h);
    await scanSample(t);
    await t.tap(find.text('حفظ'));
    await t.pumpAndSettle();
    await t.tap(find.text('مقهى النخيل الذهبي'));
    await t.pumpAndSettle();
    expect(find.text('الفاتورة'), findsOneWidget);
    await t.tap(find.byIcon(Icons.edit));
    await t.pumpAndSettle();
    expect(find.text('تعديل الفاتورة'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextFormField, 'مقهى النخيل الذهبي'), 'مقهى الواحة');
    await t.tap(find.text('حفظ'));
    await t.pumpAndSettle();
    expect((await h.store.all()).single.merchant, 'مقهى الواحة');
    expect(find.text('مقهى الواحة'), findsOneWidget);
    await t.tap(find.byIcon(Icons.delete_outline));
    await t.pumpAndSettle();
    await t.tap(find.text('حذف'));
    await t.pumpAndSettle();
    expect(await h.store.all(), isEmpty);
    expect(find.text('لا توجد فواتير بعد'), findsOneWidget);
  });

  testWidgets('summary tab and CSV export', (t) async {
    final h = Harness();
    await boot(t, h);
    await h.state.save(h.state.draftFromText(sampleCafeAr.text).receipt);
    await h.state.save(h.state.draftFromText(sampleFuelAr.text).receipt);
    await h.state.save(h.state.draftFromText(sampleMarketEn.text).receipt);
    await t.pumpAndSettle();
    await t.tap(find.text('الملخص'));
    await t.pumpAndSettle();
    // April 2026 is the newest month: only the market receipt, 195.50
    expect(find.text('195.50 ر.س'), findsWidgets); // total card + its category row
    await t.tap(find.text('مارس 2026'));
    await t.pumpAndSettle();
    // March: cafe 69.00 + fuel 92.00 = 161.00
    expect(find.text('161.00 ر.س'), findsOneWidget);
    expect(find.text('مطاعم ومقاهي'), findsOneWidget);
    await t.scrollUntilVisible(find.text('تصدير هذا الشهر CSV'), 300,
        scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('تصدير هذا الشهر CSV'));
    await t.pumpAndSettle();
    expect(h.exports.single.$1, 'fatoora-2026-03.csv');
    final csv = h.exports.single.$2;
    expect(csv, contains('مقهى النخيل الذهبي'));
    expect(csv, isNot(contains('FRESH BASKET')));
  });

  testWidgets('language toggle switches to English LTR and persists', (t) async {
    final h = Harness();
    await boot(t, h);
    await t.tap(find.text('English'));
    await t.pumpAndSettle();
    expect(find.text('No receipts yet'), findsOneWidget);
    expect(Directionality.of(t.element(find.text('Fatoora Scan'))), TextDirection.ltr);
    expect(await h.store.getSetting('lang'), 'en');
  });
}

class _FailingOcr implements OcrEngine {
  @override
  Future<String> recognize(String imagePath) async => throw Exception('boom');
}
