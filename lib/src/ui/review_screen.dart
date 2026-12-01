import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../domain/models.dart';
import '../domain/money.dart';
import '../domain/text_normalizer.dart';
import 'widgets.dart';

/// Shows what was read and lets the user correct it before saving. Used for a
/// new scan (a draft) and for editing a saved receipt.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({
    super.key,
    required this.draft,
    this.manual = false,
    this.editing = false,
  });

  final Draft draft;

  /// Started from "enter manually": there is no scan to review.
  final bool manual;

  /// Editing a saved receipt instead of saving a new one.
  final bool editing;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _merchant;
  late final TextEditingController _subtotal;
  late final TextEditingController _vat;
  late final TextEditingController _total;
  late final TextEditingController _vatNumber;
  late DateTime _date;
  late ExpenseCategory _category;
  late ReceiptType _type;
  late List<LineItem> _items;
  late final String _amountsAtStart;

  Receipt get _r => widget.draft.receipt;

  @override
  void initState() {
    super.initState();
    _merchant = TextEditingController(text: _r.merchant);
    _subtotal = TextEditingController(text: formatPlain(_r.subtotal));
    _vat = TextEditingController(text: formatPlain(_r.vat));
    _total = TextEditingController(text: formatPlain(_r.total));
    _vatNumber = TextEditingController(text: _r.vatNumber ?? '');
    _date = _r.date;
    _category = _r.category;
    _type = _r.type;
    _items = [..._r.items];
    _amountsAtStart = _amountsKey();
  }

  String _amountsKey() => '${_subtotal.text}|${_vat.text}|${_total.text}';

  @override
  void dispose() {
    for (final c in [_merchant, _subtotal, _vat, _total, _vatNumber]) {
      c.dispose();
    }
    super.dispose();
  }

  int? _amount(String text) => parseHalalas(normalizeDigits(text).trim());

  String? _validateAmount(String? v, String invalid) {
    final a = _amount(v ?? '');
    return a == null ? invalid : null;
  }

  void _recalcVat() {
    final t = _amount(_total.text);
    if (t == null) return;
    final vat = vatOfInclusive(t);
    setState(() {
      _vat.text = formatPlain(vat);
      _subtotal.text = formatPlain(t - vat);
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(DateTime.now().year + 1, 12, 31),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final app = AppScope.of(context);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final saveMessage = app.s.saved;
    final unchanged = _amountsKey() == _amountsAtStart;
    final vatNo = normalizeDigits(_vatNumber.text).replaceAll(RegExp(r'\s'), '');
    // The user has reviewed the receipt, so scan warnings are cleared. The
    // only one kept is "VAT is estimated" while the amounts are untouched.
    final flags = <ReviewFlag>{
      if (unchanged && _r.flags.contains(ReviewFlag.vatEstimated))
        ReviewFlag.vatEstimated,
    };
    final receipt = _r.copyWith(
      merchant: _merchant.text.trim(),
      date: _date,
      category: _category,
      type: _type,
      items: _items,
      subtotal: _amount(_subtotal.text)!,
      vat: _amount(_vat.text)!,
      total: _amount(_total.text)!,
      vatNumber: vatNo.isEmpty ? null : vatNo,
      flags: flags,
    );
    await app.save(receipt, suggested: widget.draft.suggested);
    messenger.showSnackBar(SnackBar(content: Text(saveMessage)));
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final invalid = s.invalidAmount;
    return Scaffold(
      appBar: AppBar(title: Text(widget.editing ? s.editReceipt : s.review)),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (!widget.manual) FlagsBanner(flags: _r.flags, title: s.checkThese),
            TextFormField(
              controller: _merchant,
              decoration: InputDecoration(labelText: s.merchant),
              validator: (v) => (v == null || v.trim().isEmpty) ? s.required : null,
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: InputDecoration(
                    labelText: s.date, suffixIcon: const Icon(Icons.calendar_today)),
                child: Text(dayKey(_date)),
              ),
            ),
            const SizedBox(height: 12),
            Text(s.category, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final c in ExpenseCategory.values)
                  ChoiceChip(
                    label: Text(s.categoryLabel(c)),
                    avatar: Icon(categoryIcons[c], size: 18),
                    selected: _category == c,
                    onSelected: (_) => setState(() => _category = c),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(s.type, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final t in ReceiptType.values)
                  ChoiceChip(
                    label: Text(s.typeLabel(t)),
                    selected: _type == t,
                    onSelected: (_) => setState(() => _type = t),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            _amountField(_subtotal, s.subtotal, invalid),
            const SizedBox(height: 12),
            _amountField(_vat, s.vat, invalid),
            const SizedBox(height: 12),
            _amountField(_total, s.total, invalid),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: _recalcVat,
                icon: const Icon(Icons.calculate),
                label: Text(s.recalcVat),
              ),
            ),
            const SizedBox(height: 4),
            TextFormField(
              controller: _vatNumber,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: s.vatNumber),
            ),
            const SizedBox(height: 16),
            Text(s.items, style: Theme.of(context).textTheme.titleMedium),
            if (_items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(s.noItems),
              ),
            for (var i = 0; i < _items.length; i++)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(_items[i].quantity > 1
                    ? '${_items[i].name} × ${_items[i].quantity}'
                    : _items[i].name),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(formatMoney(_items[i].total)),
                  IconButton(
                    tooltip: s.delete,
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => _items.removeAt(i)),
                  ),
                ]),
              ),
            if (_r.rawText.isNotEmpty)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(s.rawText),
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: SelectableText(_r.rawText),
                  ),
                ],
              ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check),
              label: Text(s.save),
            ),
          ],
        ),
      ),
    );
  }

  Widget _amountField(TextEditingController c, String label, String invalid) =>
      TextFormField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
            labelText: label, suffixText: AppScope.of(context).s.currency),
        validator: (v) => _validateAmount(v, invalid),
      );
}
