import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:flutter/material.dart';

import '../../domain/pos_models.dart';

/// Compact vertical category navigation for the landscape POS catalog.
class CategoryRail extends StatelessWidget {
  const CategoryRail({
    super.key,
    required this.categories,
    required this.selectedCategoryId,
    required this.onSelected,
  });

  final List<PosCategory> categories;
  final int? selectedCategoryId;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 18, 10, 12),
            child: Text(
              context.tr('CATEGORIES'),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 14),
              children: [
                _CategoryRailItem(
                  label: context.tr('All products'),
                  icon: Icons.grid_view_rounded,
                  selected: selectedCategoryId == null,
                  onTap: () => onSelected(null),
                ),
                for (final category in categories)
                  _CategoryRailItem(
                    label: category.name,
                    icon: _iconFor(category.name),
                    selected: selectedCategoryId == category.id,
                    onTap: () => onSelected(category.id),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconFor(String name) {
    final value = name.toLowerCase();
    if (value.contains('coffee')) return Icons.local_cafe_rounded;
    if (value.contains('tea')) return Icons.emoji_food_beverage_rounded;
    if (value.contains('bak') || value.contains('cake')) {
      return Icons.bakery_dining_rounded;
    }
    if (value.contains('food') || value.contains('meal')) {
      return Icons.lunch_dining_rounded;
    }
    if (value.contains('cold') || value.contains('ice')) {
      return Icons.ac_unit_rounded;
    }
    return Icons.category_rounded;
  }
}

class _CategoryRailItem extends StatelessWidget {
  const _CategoryRailItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Material(
        color: selected ? colors.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(13),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: selected ? colors.primary.withValues(alpha: .28) : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 19,
                  color: selected ? colors.onPrimaryContainer : colors.onSurfaceVariant,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: selected ? colors.onPrimaryContainer : colors.onSurface,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
