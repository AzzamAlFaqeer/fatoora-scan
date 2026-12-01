import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../domain/models.dart';
import '../domain/money.dart';
import 'photo_image.dart';
import 'review_screen.dart';
import 'widgets.dart';

class DetailScreen extends StatelessWidget {
  const DetailScreen({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final matches = app.receipts.where((r) => r.id == id);
    if (matches.isEmpty) return Scaffold(appBar: AppBar());
    final r = matches.first;
    final scheme = Theme.of(context).colorScheme;

    Future<void> confirmDelete() async {
      final nav = Navigator.of(context);
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(s.deleteConfirm),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.cancel)),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.delete)),
          ],
        ),
      );
      if (ok == true) {
        await app.delete(id);
        nav.pop();
      }
    }

    Widget row(String label, String value, {bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            Expanded(child: Text(label)),
            Text(value,
                style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          ]),
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(s.receipt),
        actions: [
          IconButton(
            tooltip: s.edit,
            icon: const Icon(Icons.edit),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) =>
                    ReviewScreen(draft: Draft(r, r.category), editing: true))),
          ),
          IconButton(
            tooltip: s.delete,
            icon: Icon(Icons.delete_outline, color: scheme.error),
            onPressed: confirmDelete,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(children: [
            CategoryAvatar(r.category),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.merchant, style: Theme.of(context).textTheme.titleLarge),
                Text(
                    '${dayKey(r.date)} · ${s.categoryLabel(r.category)} · ${s.typeLabel(r.type)}'),
              ]),
            ),
          ]),
          const SizedBox(height: 12),
          FlagsBanner(flags: r.flags, title: s.needsReview),
          if (r.photoPath != null) ...[
            GestureDetector(
              onTap: () => showDialog<void>(
                context: context,
                builder: (ctx) => Dialog(
                  child: InteractiveViewer(child: receiptImage(r.photoPath!)),
                ),
              ),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: receiptImage(r.photoPath!, height: 280),
              ),
            ),
            const SizedBox(height: 8),
          ],
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                row(s.subtotal, '${formatMoney(r.subtotal)} ${s.currency}'),
                row(s.vat, '${formatMoney(r.vat)} ${s.currency}'),
                const Divider(),
                row(s.total, '${formatMoney(r.total)} ${s.currency}', bold: true),
                if (r.vatNumber != null) row(s.vatNumber, r.vatNumber!),
              ]),
            ),
          ),
          const SizedBox(height: 8),
          Text(s.items, style: Theme.of(context).textTheme.titleMedium),
          if (r.items.isEmpty) Padding(padding: const EdgeInsets.all(8), child: Text(s.noItems)),
          for (final i in r.items)
            row(i.quantity > 1 ? '${i.name} × ${i.quantity}' : i.name, formatMoney(i.total)),
        ],
      ),
    );
  }
}
