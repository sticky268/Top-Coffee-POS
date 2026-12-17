import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/widgets/app_buttons.dart' as pos_ui;
import '../../../../core/theme/app_surfaces.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../application/cart_controller.dart';
import '../../domain/pos_models.dart';

class CartLineTile extends ConsumerWidget {
  const CartLineTile({super.key, required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final currency = NumberFormat.currency(symbol: '\$');
    final cartNotifier = ref.read(cartControllerProvider.notifier);

    // "Latte — Medium" for a variant line, plain "Latte" otherwise — this
    // is what makes different variants of the same product visibly
    // distinct in the cart (Part 8's explicit example).
    final title = item.variant != null
        ? '${item.product.name} — ${item.variant!.name}'
        : item.product.name;

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (item.configurationLabel.isNotEmpty)
          Text(item.configurationLabel, style: theme.textTheme.bodySmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '${currency.format(item.unitPrice)} each',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
    final quantity = Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          pos_ui.IconButton(
            icon: const Icon(Icons.remove, size: 18),
            tooltip: context.tr('Decrease quantity'),
            onPressed: () => cartNotifier.decrementQuantity(item.lineKey),
          ),
          Text('${item.quantity}', style: theme.textTheme.titleSmall),
          pos_ui.IconButton(
            icon: const Icon(Icons.add, size: 18),
            tooltip: context.tr('Increase quantity'),
            onPressed: () => cartNotifier.incrementQuantity(item.lineKey),
          ),
        ],
      ),
    );
    final trailing = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        pos_ui.IconButton(
          icon: Icon(
            Icons.delete_outline,
            color: theme.colorScheme.error,
            size: 20,
          ),
          tooltip: context.tr('Remove item'),
          onPressed: () => cartNotifier.removeItem(item.lineKey),
        ),
        Text(
          currency.format(item.lineTotal),
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
    return Container(
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      padding: const EdgeInsets.all(10),
      decoration:
          AppSurfaces.decoration(theme.colorScheme, radius: AppRadius.control),
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth < 310 ||
              MediaQuery.textScalerOf(context).scale(14) > 20) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                details,
                const SizedBox(height: 10),
                Row(children: [quantity, const Spacer(), trailing]),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: details),
              const SizedBox(width: 10),
              quantity,
              const SizedBox(width: 10),
              trailing,
            ],
          );
        },
      ),
    );
  }
}
