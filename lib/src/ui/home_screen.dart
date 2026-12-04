import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../domain/models.dart';
import '../domain/money.dart';
import 'detail_screen.dart';
import 'review_screen.dart';
import 'summary_screen.dart';
import 'widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  Future<void> _scan({required bool camera}) async {
    final app = AppScope.of(context);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final path = await app.pickImage(camera: camera);
    if (path == null) return;
    await _readAndReview(() => app.scan(path), nav, messenger);
  }

  Future<void> _sample() async {
    final app = AppScope.of(context);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await _readAndReview(() async => app.nextSampleDraft(), nav, messenger);
  }

  Future<void> _readAndReview(Future<Draft> Function() read, NavigatorState nav,
      ScaffoldMessengerState messenger) async {
    final app = AppScope.of(context);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        content: Row(children: [
          const CircularProgressIndicator(),
          const SizedBox(width: 16),
          Expanded(child: Text(app.s.readingReceipt)),
        ]),
      ),
    );
    Draft? draft;
    try {
      draft = await read();
    } catch (_) {
      draft = null;
    }
    if (!mounted) return;
    nav.pop(); // progress dialog
    if (draft == null) {
      messenger.showSnackBar(SnackBar(content: Text(app.s.ocrFailed)));
      return;
    }
    final d = draft;
    await nav.push(MaterialPageRoute<void>(builder: (_) => ReviewScreen(draft: d)));
  }

  Future<void> _manual() async {
    final app = AppScope.of(context);
    final d = app.draftFromText('');
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => ReviewScreen(draft: d, manual: true)));
  }

  void _openScanSheet() {
    final s = AppScope.of(context).s;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ...[
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: Text(s.camera),
              onTap: () {
                Navigator.pop(ctx);
                _scan(camera: true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: Text(s.gallery),
              onTap: () {
                Navigator.pop(ctx);
                _scan(camera: false);
              },
            ),
          ],
          if (AppScope.of(context).showSample)
          ListTile(
            leading: const Icon(Icons.auto_awesome),
            title: Text(s.sample),
            onTap: () {
              Navigator.pop(ctx);
              _sample();
            },
          ),
          ListTile(
            leading: const Icon(Icons.edit_note),
            title: Text(s.enterManually),
            onTap: () {
              Navigator.pop(ctx);
              _manual();
            },
          ),
          if (kIsWeb)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Text(s.webDemoNote, style: Theme.of(ctx).textTheme.bodySmall),
            ),
        ]),
      ),
    );
  }

  Future<void> _deleteAll() async {
    final app = AppScope.of(context);
    final s = app.s;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.deleteAllTitle),
        content: Text(s.deleteAllConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.delete)),
        ],
      ),
    );
    if (ok == true) await app.deleteAll();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    return Scaffold(
      appBar: AppBar(
        title: Text(s.appName),
        actions: [
          TextButton(
            onPressed: () => app.setArabic(!app.arabic),
            child: Text(s.language),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'privacy') {
                showDialog<void>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(s.privacy),
                    content: Text(s.privacyText),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel))
                    ],
                  ),
                );
              } else if (v == 'wipe') {
                _deleteAll();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'privacy', child: Text(s.privacy)),
              PopupMenuItem(value: 'wipe', child: Text(s.deleteAllTitle)),
            ],
          ),
        ],
      ),
      body: _tab == 0 ? const _HistoryTab() : const SummaryTab(),
      floatingActionButton: _tab == 0
          ? FloatingActionButton.extended(
              onPressed: _openScanSheet,
              icon: const Icon(Icons.document_scanner),
              label: Text(s.scan),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.receipt_long), label: s.history),
          NavigationDestination(icon: const Icon(Icons.pie_chart), label: s.summary),
        ],
      ),
    );
  }
}

class _HistoryTab extends StatefulWidget {
  const _HistoryTab();

  @override
  State<_HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<_HistoryTab> {
  ReceiptType? _filter;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    if (app.receipts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.receipt_long, size: 72, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 16),
            Text(s.emptyTitle, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(s.emptyBody, textAlign: TextAlign.center),
          ]),
        ),
      );
    }
    final list = _filter == null
        ? app.receipts
        : app.receipts.where((r) => r.type == _filter).toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: Wrap(spacing: 8, children: [
          ChoiceChip(
            label: Text(s.all),
            selected: _filter == null,
            onSelected: (_) => setState(() => _filter = null),
          ),
          for (final t in ReceiptType.values)
            ChoiceChip(
              label: Text(s.typeLabel(t)),
              selected: _filter == t,
              onSelected: (_) => setState(() => _filter = t),
            ),
        ]),
      ),
      Expanded(
        child: ListView.builder(
          padding: const EdgeInsets.only(bottom: 96, top: 8),
          itemCount: list.length,
          itemBuilder: (context, i) => _ReceiptTile(list[i]),
        ),
      ),
    ]);
  }
}

class _ReceiptTile extends StatelessWidget {
  const _ReceiptTile(this.r);
  final Receipt r;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        leading: CategoryAvatar(r.category),
        title: Text(r.merchant, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${dayKey(r.date)} · ${s.categoryLabel(r.category)}'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('${formatMoney(r.total)} ${s.currency}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            if (r.flags.isNotEmpty)
              Icon(Icons.warning_amber_rounded,
                  size: 16, color: Theme.of(context).colorScheme.tertiary),
          ],
        ),
        onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => DetailScreen(id: r.id!))),
      ),
    );
  }
}
