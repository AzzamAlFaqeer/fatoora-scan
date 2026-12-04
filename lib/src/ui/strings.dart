import '../domain/models.dart';

/// All user-visible text, Arabic first and English second. A plain class keeps
/// the app free of code generation; tests can read any string directly.
class Strings {
  const Strings(this.ar);
  final bool ar;

  String _(String a, String e) => ar ? a : e;

  String get appName => _('فاتورة سكان', 'Fatoora Scan');
  String get history => _('السجل', 'History');
  String get summary => _('الملخص', 'Summary');
  String get scan => _('مسح فاتورة', 'Scan receipt');
  String get camera => _('التقاط صورة', 'Take a photo');
  String get gallery => _('اختيار من المعرض', 'Choose from gallery');
  String get sample => _('جرّب فاتورة تجريبية', 'Try a sample receipt');
  String get readingReceipt => _('جارٍ قراءة الفاتورة...', 'Reading the receipt...');
  String get ocrFailed => _('تعذّرت قراءة الصورة. جرّب صورة أوضح أو أدخل البيانات يدويًا.',
      'Could not read the image. Try a clearer photo or enter the data by hand.');
  String get enterManually => _('إدخال يدوي', 'Enter manually');
  String get emptyTitle => _('لا توجد فواتير بعد', 'No receipts yet');
  String get emptyBody => _('صوّر فاتورة وسيقرأها التطبيق على جهازك، دون إرسال أي شيء عبر الإنترنت.',
      'Photograph a receipt. It is read on your phone and nothing is sent over the internet.');
  String get review => _('مراجعة الفاتورة', 'Review receipt');
  String get editReceipt => _('تعديل الفاتورة', 'Edit receipt');
  String get receipt => _('الفاتورة', 'Receipt');
  String get merchant => _('المتجر', 'Merchant');
  String get date => _('التاريخ', 'Date');
  String get category => _('الفئة', 'Category');
  String get subtotal => _('قبل الضريبة', 'Subtotal');
  String get vat => _('ضريبة القيمة المضافة', 'VAT');
  String get total => _('الإجمالي', 'Total');
  String get vatNumber => _('الرقم الضريبي', 'VAT number');
  String get items => _('الأصناف', 'Items');
  String get noItems => _('لم تُقرأ أصناف', 'No items were read');
  String get save => _('حفظ', 'Save');
  String get delete => _('حذف', 'Delete');
  String get cancel => _('إلغاء', 'Cancel');
  String get edit => _('تعديل', 'Edit');
  String get recalcVat => _('احسب الضريبة من الإجمالي (15%)', 'Work out VAT from total (15%)');
  String get rawText => _('النص المقروء', 'Text that was read');
  String get checkThese => _('راجع هذه النقاط قبل الحفظ', 'Please check before saving');
  String get needsReview => _('تحتاج مراجعة', 'Needs review');
  String get invalidAmount => _('أدخل مبلغًا صحيحًا مثل 115.00', 'Enter a valid amount such as 115.00');
  String get required => _('مطلوب', 'Required');
  String get deleteConfirm => _('حذف هذه الفاتورة؟', 'Delete this receipt?');
  String get deleteAllTitle => _('حذف كل البيانات', 'Delete all data');
  String get deleteAllConfirm => _(
      'سيتم حذف كل الفواتير وصورها المحفوظة على هذا الجهاز نهائيًا.',
      'Every receipt and photo saved on this device will be deleted permanently.');
  String get saved => _('تم الحفظ', 'Saved');
  String get language => _('English', 'العربية');
  String get privacy => _('الخصوصية', 'Privacy');
  String get privacyText => _(
      'القراءة تتم على جهازك. لا حسابات ولا خوادم ولا إعلانات. الفواتير وصورها تُحفظ محليًا فقط.',
      'Reading happens on your phone. No accounts, no servers, no ads. Receipts and their photos are stored locally only.');
  String get receiptsCount => _('عدد الفواتير', 'Receipts');
  String get type => _('النوع', 'Type');
  String get all => _('الكل', 'All');
  String get photo => _('صورة الفاتورة', 'Receipt photo');
  String get byCategory => _('حسب الفئة', 'By category');
  String get noDataMonth => _('لا فواتير في هذا الشهر', 'No receipts this month');
  String get exportMonth => _('تصدير هذا الشهر CSV', 'Export this month (CSV)');
  String get exportAll => _('تصدير الكل CSV', 'Export all (CSV)');
  String get nothingToExport => _('لا توجد فواتير للتصدير', 'Nothing to export');
  String get currency => _('ر.س', 'SAR');
  String get webDemoNote => _(
      'نسخة الويب: تُقرأ الصورة داخل المتصفح ولا تُرفع إلى أي خادم. أول قراءة تنزّل محرك القراءة وقد تستغرق وقتًا أطول، والفواتير لا تُحفظ بعد إغلاق الصفحة.',
      'Web version: the photo is read inside your browser and is never uploaded. The first scan downloads the reading engine and takes longer. Receipts are not kept after you close the page.');

  List<String> get csvHeaders => ar
      ? const ['التاريخ', 'المتجر', 'الفئة', 'النوع', 'قبل الضريبة', 'الضريبة', 'الإجمالي', 'العملة', 'الرقم الضريبي', 'الأصناف', 'تحتاج مراجعة']
      : const ['Date', 'Merchant', 'Category', 'Type', 'Subtotal', 'VAT', 'Total', 'Currency', 'VAT number', 'Items', 'Needs review'];

  String typeLabel(ReceiptType t) => switch (t) {
        ReceiptType.purchase => _('شراء', 'Purchase'),
        ReceiptType.sale => _('بيع', 'Sale'),
        ReceiptType.refund => _('مرتجع', 'Refund'),
      };

  String categoryLabel(ExpenseCategory c) => switch (c) {
        ExpenseCategory.food => _('مطاعم ومقاهي', 'Food & drinks'),
        ExpenseCategory.groceries => _('بقالة', 'Groceries'),
        ExpenseCategory.fuel => _('وقود', 'Fuel'),
        ExpenseCategory.health => _('صحة', 'Health'),
        ExpenseCategory.transport => _('مواصلات', 'Transport'),
        ExpenseCategory.bills => _('فواتير وخدمات', 'Bills & services'),
        ExpenseCategory.shopping => _('تسوّق', 'Shopping'),
        ExpenseCategory.other => _('أخرى', 'Other'),
      };

  String flag(ReviewFlag f) => switch (f) {
        ReviewFlag.merchantMissing => _('لم يُقرأ اسم المتجر.', 'The merchant name was not read.'),
        ReviewFlag.dateMissing => _('لم يُقرأ التاريخ. وُضع تاريخ اليوم، عدّله إن لزم.',
            'The date was not read. Today is filled in, change it if needed.'),
        ReviewFlag.totalMissing => _('لم يُعثر على سطر الإجمالي. المبلغ تخمين، تأكد منه.',
            'No total line was found. The amount is a guess, please check it.'),
        ReviewFlag.totalsMismatch => _('الأرقام لا تتطابق (قبل الضريبة + الضريبة ≠ الإجمالي، أو الضريبة ليست 15%). قارن مع الفاتورة.',
            'The numbers do not agree (subtotal + VAT ≠ total, or VAT is not 15%). Compare with the receipt.'),
        ReviewFlag.itemsMismatch => _('مجموع الأصناف لا يساوي مبلغ الفاتورة، ربما فات صنف أو قُرئ سعر خطأ.',
            'The items do not add up to the receipt amount; an item may be missing or misread.'),
        ReviewFlag.vatEstimated => _('الضريبة محسوبة (الإجمالي ÷ 1.15) وليست مقروءة من الفاتورة.',
            'VAT is calculated (total ÷ 1.15), not read from the receipt.'),
        ReviewFlag.vatNumberInvalid => _('الرقم الضريبي ليس بالشكل المعتاد (15 رقمًا يبدأ وينتهي بـ 3).',
            'The VAT number does not have the usual shape (15 digits starting and ending with 3).'),
      };

  static const _monthsAr = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
  static const _monthsEn = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
  String monthYear(int year, int month) =>
      '${(ar ? _monthsAr : _monthsEn)[month - 1]} $year';
}
