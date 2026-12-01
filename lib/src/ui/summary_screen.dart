import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../domain/money.dart';
import '../domain/monthly_summary.dart';
import 'widgets.dart';

class SummaryTab extends StatefulWidget {
  const SummaryTab({super.key});

  @override
  State<SummaryTab> createState() => _SummaryTabState();
}

class _SummaryTabState extends State<SummaryTab> {
  (int, int)? _month;

  Future<void> _export(List<Receipt> list, String name) async {
    final app = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (list.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(app.s.nothingToExport)));
      return;
    }
    await app.exportCsv(name, app.csvFor(list));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final months = monthsWithReceipts(app.receipts);
    if (months.isEmpty) {
      return Center(child: Text(s.noDataMonth));
    }
    final current = (_month != null && months.contains(_month)) ? _month! : months.first;
    final sum = summarize(app.receipts, current.$1, current.$2);
    final inMonth = app.receipts
        .where((r) => r.date.year == current.$1 && r.date.month == current.$2)
        .toList();
    final ranked = sum.ranked;
    // A refund can make a category (or the month) negative; the pie chart
    // only shows positive slices, the list below keeps the signed values.
    final pie = ranked.where((e) => e.value > 0).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(spacing: 8, children: [
          for (final m in months)
            ChoiceChip(
              label: Text(s.monthYear(m.$1, m.$2)),
              selected: m == current,
              onSelected: (_) => setState(() => _month = m),
            ),
        ]),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Text(s.total, style: Theme.of(context).textTheme.labelLarge),
              Text('${formatMoney(sum.total)} ${s.currency}',
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                _stat(context, s.vat, '${formatMoney(sum.vat)} ${s.currency}'),
                _stat(context, s.receiptsCount, '${sum.count}'),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Text(s.byCategory, style: Theme.of(context).textTheme.titleMedium),
        SizedBox(
          height: 200,
          child: PieChart(PieChartData(
            sectionsSpace: 2,
            centerSpaceRadius: 40,
            sections: [
              for (final e in pie)
                PieChartSectionData(
                  value: e.value.toDouble(),
                  color: categoryColors[e.key],
                  title:
                      '${(e.value * 100 / pie.fold<int>(0, (a, b) => a + b.value)).round()}%',
                  titleStyle: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                  radius: 60,
                ),
            ],
          )),
        ),
        for (final e in ranked)
          ListTile(
            dense: true,
            leading: CategoryAvatar(e.key),
            title: Text(s.categoryLabel(e.key)),
            trailing: Text('${formatMoney(e.value)} ${s.currency}'),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _export(inMonth,
              'fatoora-${current.$1}-${current.$2.toString().padLeft(2, '0')}.csv'),
          icon: const Icon(Icons.ios_share),
          label: Text(s.exportMonth),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _export(app.receipts, 'fatoora-all.csv'),
          icon: const Icon(Icons.ios_share),
          label: Text(s.exportAll),
        ),
      ],
    );
  }

  Widget _stat(BuildContext context, String label, String value) => Column(children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        Text(value, style: Theme.of(context).textTheme.titleMedium),
      ]);
}
