import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/coffee_studio_theme.dart';
import '../../../orders/presentation/widgets/order_status_helpers.dart';
import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:flutter/material.dart';

/// Presentation only: callers provide the already calculated currency value.
class CheckoutAmountRow extends StatelessWidget {
  const CheckoutAmountRow({
    super.key,
    required this.label,
    required this.value,
    this.emphasized = false,
    this.valueColor,
    this.labelColor,
    this.labelWidget,
  });
  final String label, value;
  final Widget? labelWidget;
  final bool emphasized;
  final Color? valueColor, labelColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labelText = labelWidget ??
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: labelColor ?? theme.colorScheme.onSurfaceVariant,
          ),
        );
    final valueText = Text(
      value,
      maxLines: 1,
      softWrap: false,
      style: (emphasized
              ? theme.textTheme.headlineSmall
              : theme.textTheme.bodyLarge)
          ?.copyWith(
              fontWeight: FontWeight.w700,
              color: valueColor,
              fontFeatures: const [FontFeature.tabularFigures()]),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked = MediaQuery.textScalerOf(context).scale(14) > 20 ||
              constraints.maxWidth < 240 ||
              (value.length > 10 && constraints.maxWidth < 420);
          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                labelText,
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: valueText,
                  ),
                ),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: labelText),
              const SizedBox(width: 12),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: valueText,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class CheckoutTotalCard extends StatelessWidget {
  const CheckoutTotalCard({
    super.key,
    this.label = 'Total',
    required this.value,
  });
  final String label, value;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: CoffeeStudioTheme.saleGradient,
        border: Border.all(color: const Color(0x337ddfc2)),
        borderRadius: BorderRadius.circular(AppRadius.panel),
      ),
      child: CheckoutAmountRow(
        label: context.tr(label),
        value: value,
        emphasized: true,
        labelColor: const Color(0xffd1ece4),
        valueColor: Colors.white,
      ),
    );
  }
}

class CheckoutChange extends StatelessWidget {
  const CheckoutChange(
      {super.key, required this.change, required this.format, this.equivalent});
  final double? change;
  final String Function(double) format;
  final String? equivalent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final short = (change ?? 0) < 0;
    final accent = change == null
        ? theme.colorScheme.onSurfaceVariant
        : short
            ? theme.colorScheme.error
            : checkoutSavingsColor(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: .09),
        border: Border.all(color: accent.withValues(alpha: .24)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CheckoutAmountRow(
            label: context.tr(short ? 'Short by' : 'Change'),
            value: change == null ? '—' : format(change!.abs()),
            labelColor: accent,
            valueColor: accent,
            emphasized: true),
        if (equivalent != null)
          Text(equivalent!,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(color: accent)),
      ]),
    );
  }
}

Color checkoutSavingsColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? const Color(0xff91e3c9)
        : const Color(0xff095945);

class TenderShortcuts extends StatelessWidget {
  const TenderShortcuts(
      {super.key,
      required this.labels,
      required this.onSelected,
      this.compact = false});
  final List<String> labels;
  final ValueChanged<int>? onSelected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(builder: (context, box) {
      final minWidth =
          MediaQuery.textScalerOf(context).scale(compact ? 120 : 155);
      final count =
          ((box.maxWidth + 8) / (minWidth + 8)).floor().clamp(1, labels.length);
      return Wrap(spacing: 8, runSpacing: 8, children: [
        for (var i = 0; i < labels.length; i++)
          SizedBox(
              width: (box.maxWidth - 8 * (count - 1)) / count,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13))),
                onPressed: onSelected == null ? null : () => onSelected!(i),
                child: Text(labels[i], textAlign: TextAlign.center),
              )),
      ]);
    });
  }
}

class CheckoutChoice {
  const CheckoutChoice(this.value, this.label, this.icon);
  factory CheckoutChoice.payment(String method) => CheckoutChoice(
      method,
      paymentMethodLabel(method),
      switch (method) {
        'cash' => Icons.payments_outlined,
        'card' => Icons.credit_card_rounded,
        'qr' => Icons.qr_code_rounded,
        'split' => Icons.call_split_rounded,
        _ => Icons.payment_rounded,
      });
  final String value, label;
  final IconData icon;
}

class CheckoutChoiceSelector extends StatelessWidget {
  const CheckoutChoiceSelector({
    super.key,
    required this.choices,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
  });
  final List<CheckoutChoice> choices;
  final String selected;
  final ValueChanged<String> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;
        if (choices.isEmpty) return const SizedBox.shrink();
        final columns =
            largeText || constraints.maxWidth < 260 || choices.length == 1
                ? 1
                : constraints.maxWidth >= 600
                    ? choices.length
                    : 2;
        final width = (constraints.maxWidth - (columns - 1) * 8) / columns;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final choice in choices)
              SizedBox(
                width: width,
                child: Semantics(
                  selected: selected == choice.value,
                  child: OutlinedButton.icon(
                    onPressed: enabled ? () => onChanged(choice.value) : null,
                    style: OutlinedButton.styleFrom(
                      textStyle: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      minimumSize:
                          const Size.fromHeight(AppSizes.posActionHeight),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppRadius.control)),
                      backgroundColor: selected == choice.value
                          ? checkoutSavingsColor(context).withValues(alpha: .12)
                          : theme.colorScheme.surfaceContainerLow,
                      foregroundColor: selected == choice.value
                          ? checkoutSavingsColor(context)
                          : theme.colorScheme.onSurface,
                      side: BorderSide(
                        width: selected == choice.value ? 2 : 1,
                        color: selected == choice.value
                            ? checkoutSavingsColor(context)
                            : theme.colorScheme.outlineVariant,
                      ),
                    ),
                    icon: Icon(
                        selected == choice.value
                            ? Icons.check_circle_rounded
                            : choice.icon,
                        size: 20),
                    label: Text(context.tr(choice.label),
                        textAlign: TextAlign.center),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class CheckoutOrderLine extends StatelessWidget {
  const CheckoutOrderLine({
    super.key,
    required this.title,
    this.variant,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
  });
  final String title, unitPrice, lineTotal;
  final String? variant;
  final int quantity;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          if (variant != null)
            Text(
              variant!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: 8),
          CheckoutAmountRow(label: '$quantity × $unitPrice', value: lineTotal),
        ],
      ),
    );
  }
}
