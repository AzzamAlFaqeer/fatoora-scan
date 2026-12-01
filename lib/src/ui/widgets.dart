import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../domain/models.dart';

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

const categoryColors = <ExpenseCategory, Color>{
  ExpenseCategory.food: Color(0xFFEF6C00),
  ExpenseCategory.groceries: Color(0xFF2E7D32),
  ExpenseCategory.fuel: Color(0xFF455A64),
  ExpenseCategory.health: Color(0xFFC62828),
  ExpenseCategory.transport: Color(0xFF1565C0),
  ExpenseCategory.bills: Color(0xFF6A1B9A),
  ExpenseCategory.shopping: Color(0xFFAD1457),
  ExpenseCategory.other: Color(0xFF757575),
};

const categoryIcons = <ExpenseCategory, IconData>{
  ExpenseCategory.food: Icons.restaurant,
  ExpenseCategory.groceries: Icons.shopping_basket,
  ExpenseCategory.fuel: Icons.local_gas_station,
  ExpenseCategory.health: Icons.local_pharmacy,
  ExpenseCategory.transport: Icons.directions_car,
  ExpenseCategory.bills: Icons.receipt_long,
  ExpenseCategory.shopping: Icons.shopping_bag,
  ExpenseCategory.other: Icons.category,
};

/// Amber box listing what the parser could not confirm.
class FlagsBanner extends StatelessWidget {
  const FlagsBanner({super.key, required this.flags, required this.title});

  final Set<ReviewFlag> flags;
  final String title;

  @override
  Widget build(BuildContext context) {
    if (flags.isEmpty) return const SizedBox.shrink();
    final s = AppScope.of(context).s;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.warning_amber_rounded, color: scheme.onTertiaryContainer),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title,
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(color: scheme.onTertiaryContainer)),
              ),
            ]),
            const SizedBox(height: 6),
            for (final f in ReviewFlag.values.where(flags.contains))
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('• ${s.flag(f)}',
                    style: TextStyle(color: scheme.onTertiaryContainer)),
              ),
          ],
        ),
      ),
    );
  }
}

class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar(this.category, {super.key});
  final ExpenseCategory category;

  @override
  Widget build(BuildContext context) => CircleAvatar(
        backgroundColor: categoryColors[category]!.withValues(alpha: 0.15),
        child: Icon(categoryIcons[category], color: categoryColors[category]),
      );
}
