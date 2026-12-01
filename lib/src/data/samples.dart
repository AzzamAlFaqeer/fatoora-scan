/// Synthetic receipts (invented merchants, invented VAT numbers). They stand in
/// for OCR output in the demo scan, in tests and in the README screenshots.
/// No real person, shop or tax number is used.
class SampleReceipt {
  const SampleReceipt(this.id, this.text, this.photoAsset);
  final String id;
  final String text;

  /// Bundled render of this synthetic receipt (assets/samples/), so the demo
  /// has a "photo" to show like a real scan.
  final String photoAsset;
}

const sampleCafeAr = SampleReceipt('cafe-ar', '''
مقهى النخيل الذهبي
فاتورة ضريبية مبسطة
الرقم الضريبي: ٣٠٠١٢٣٤٥٦٧٠٠٠٠٣
التاريخ: ٢٠٢٦/٠٣/١٥  ١٤:٣٢
لاتيه × ٢      ٣٠٫٠٠
كرواسان        ١٢٫٠٠
كيك الشوكولاتة  ١٨٫٠٠
المجموع قبل الضريبة  ٦٠٫٠٠
ضريبة القيمة المضافة ١٥٪  ٩٫٠٠
الإجمالي شامل الضريبة  ٦٩٫٠٠
شكراً لزيارتكم
''', 'assets/samples/cafe-ar.png');

const sampleMarketEn = SampleReceipt('market-en', '''
FRESH BASKET MARKET
Tax Invoice
VAT No: 300987654300003
Date: 02/04/2026 18:05
Rice 5kg                 45.00
Milk 2 x 7.50            15.00
Eggs tray                18.50
Dates 1kg                32.00
Olive oil 1L             59.50
Subtotal                170.00
VAT 15%                  25.50
Total (SAR)             195.50
Paid by: Mada
Thank you
''', 'assets/samples/market-en.png');

const sampleFuelAr = SampleReceipt('fuel-ar', '''
محطة الطريق السريع للوقود
فاتورة ضريبية
الرقم الضريبي 300555000100003
التاريخ ٢٠٢٦-٠٣-٢٨
بنزين ٩١   ٨٠٫٠٠
الضريبة ١٢٫٠٠
الإجمالي ٩٢٫٠٠
''', 'assets/samples/fuel-ar.png');

const samplePharmacyEn = SampleReceipt('pharmacy-en', '''
Green Leaf Pharmacy
Receipt
12 Mar 2026
Vitamin C tablets   30.00
Hand cream          20.00
Total   57.50
''', 'assets/samples/pharmacy-en.png');

const allSamples = [sampleCafeAr, sampleMarketEn, sampleFuelAr, samplePharmacyEn];
