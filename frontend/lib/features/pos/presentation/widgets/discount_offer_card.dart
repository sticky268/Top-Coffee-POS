import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:flutter/material.dart';

/// Shared saved-offer presentation for new and held orders.
class DiscountOfferCard extends StatelessWidget {
  const DiscountOfferCard(
      {super.key,
      required this.offer,
      required this.onTap,
      this.selected = false});
  final Map<String, dynamic> offer;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final value = num.tryParse(offer['value']?.toString() ?? '') ?? 0;
    final amount = offer['type'] == 'percent'
        ? '${value.toStringAsFixed(value == value.roundToDouble() ? 0 : 2)}%'
        : '\$${value.toStringAsFixed(2)}';
    final green = scheme.brightness == Brightness.dark
        ? const Color(0xff83e4ad)
        : const Color(0xff20734c);
    return Semantics(
        selected: selected,
        button: true,
        child: Material(
            color: selected
                ? green.withValues(alpha: .09)
                : scheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                    color: selected ? green : scheme.outlineVariant,
                    width: selected ? 2 : 1)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
                onTap: onTap,
                child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Expanded(
                                child: Text(
                                    offer['name']?.toString() ??
                                        context.tr('Discount'),
                                    style: theme.textTheme.titleSmall)),
                            if (selected)
                              Icon(Icons.check_circle_rounded,
                                  color: green, size: 18)
                          ]),
                          Text(
                              context
                                  .tr('{amount} off')
                                  .replaceAll('{amount}', amount),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w700)),
                          if (offer['requires_manager'] == true)
                            Text(context.tr('Manager approval required'),
                                style: theme.textTheme.bodySmall),
                        ])))));
  }
}
