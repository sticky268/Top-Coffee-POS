import 'package:flutter/material.dart';
import '../../../../core/l10n/messages.dart';
import '../../../../core/theme/app_tokens.dart';

import '../../domain/pos_models.dart';

class CategorySelector extends StatelessWidget {
  const CategorySelector({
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
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    Widget chip(String name, int? id) => Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: ChoiceChip(
            avatar: Icon(
                name.toLowerCase().contains('coffee')
                    ? Icons.local_cafe_outlined
                    : name.toLowerCase().contains('tea')
                        ? Icons.emoji_food_beverage_outlined
                        : name.toLowerCase().contains('bake')
                            ? Icons.bakery_dining_outlined
                            : Icons.grid_view_rounded,
                size: 18),
            label: Text(name),
            selected: selectedCategoryId == id,
            onSelected: (_) => onSelected(id),
            showCheckmark: false,
            labelStyle: theme.textTheme.labelLarge?.copyWith(
              color: selectedCategoryId == id
                  ? theme.colorScheme.onPrimaryContainer
                  : theme.colorScheme.onSurfaceVariant,
              fontWeight:
                  selectedCategoryId == id ? FontWeight.w700 : FontWeight.w500,
            ),
            selectedColor: theme.colorScheme.primaryContainer,
            backgroundColor: theme.colorScheme.surface,
            side: BorderSide(
                color: selectedCategoryId == id
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outlineVariant),
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md, vertical: AppSpacing.sm),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.small)),
          ),
        );
    return SizedBox(
      height: 64 + (textScale - 1).clamp(0, 3) * 24,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        children: [
          chip(context.tr('All'), null),
          for (final category in categories) ...[
            const SizedBox(width: AppSpacing.sm),
            chip(category.name, category.id),
          ],
        ],
      ),
    );
  }
}
