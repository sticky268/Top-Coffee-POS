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
        ? '${value.toStringAsFixed(value == value.roundToDouble() ? 0 : 2)}% off'
        : '\$${value.toStringAsFixed(2)} off';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: selected ? scheme.primaryContainer : scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
              color: selected ? scheme.primary : scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          selected: selected,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          leading: Icon(selected
              ? Icons.check_circle_rounded
              : Icons.local_offer_outlined),
          title: Text(offer['name']?.toString() ?? 'Discount',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700)),
          subtitle:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(amount,
                style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.primary, fontWeight: FontWeight.w700)),
            if (offer['requires_manager'] == true)
              const Text('Manager approval required'),
          ]),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: onTap,
        ),
      ),
    );
  }
}
