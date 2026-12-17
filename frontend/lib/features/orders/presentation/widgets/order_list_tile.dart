import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/widgets/app_buttons.dart' as pos_ui;
import '../../domain/order_models.dart';
import '../../../../core/l10n/messages.dart';
import 'order_badges.dart';
import 'order_status_helpers.dart';

class OrderListTile extends StatelessWidget {
  const OrderListTile({super.key, required this.order, required this.onTap});

  final OrderSummary order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasPayment = order.payments.isNotEmpty || order.payment != null;
    final indicators = PaymentIndicators(
        methods: order.payments.map((p) => p.method),
        fallback: order.payment?.method);
    final time = order.createdAt;
    final locale = MaterialLocalizations.of(context);
    final dateLabel = time == null
        ? context.tr('Time unavailable')
        : Localizations.localeOf(context).languageCode == 'km'
            ? '${locale.formatMediumDate(time)} · ${locale.formatTimeOfDay(TimeOfDay.fromDateTime(time))}'
            : DateFormat('MMM d, h:mm a').format(time);
    final badge = orderBadge(context, order.status);
    final amount = Text(NumberFormat.currency(symbol: '\$').format(order.total),
        maxLines: 1,
        softWrap: false,
        style:
            theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700));
    if (MediaQuery.sizeOf(context).width >= 900 &&
        MediaQuery.textScalerOf(context).scale(14) <= 20) {
      return Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: scheme.outlineVariant)),
        child: pos_ui.ActionSurface(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(children: [
                  Expanded(
                      flex: 3,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                "${context.tr('Order')} ${order.displayOrderReference}",
                                style: theme.textTheme.titleMedium),
                            const SizedBox(height: 4),
                            Text(
                                '$dateLabel · ${context.tr(orderTypeLabel(order.orderType))}',
                                style: theme.textTheme.bodySmall),
                            if (order.cashier != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                order.cashier!.name,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ])),
                  Expanded(
                      flex: 2,
                      child:
                          Align(alignment: Alignment.centerLeft, child: badge)),
                  if (hasPayment)
                    Expanded(
                      flex: 2,
                      child: indicators,
                    ),
                  amount,
                  const SizedBox(width: 16),
                  const Icon(Icons.chevron_right, size: 20),
                ]))),
      );
    }
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant)),
      child: pos_ui.ActionSurface(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12)),
                  child: Icon(Icons.receipt_long_outlined,
                      size: 22, color: scheme.onPrimaryContainer)),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(
                        "${context.tr('Order')} ${order.displayOrderReference}",
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                        '$dateLabel · ${context.tr(orderTypeLabel(order.orderType))}',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant)),
                  ])),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded,
                  size: 20, color: scheme.onSurfaceVariant),
            ]),
            if (order.cashier != null) ...[
              const SizedBox(height: 12),
              Text(order.cashier!.name,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant)),
            ],
            const SizedBox(height: 14),
            LayoutBuilder(builder: (context, constraints) {
              if (constraints.maxWidth < 430 ||
                  MediaQuery.textScalerOf(context).scale(14) > 20) {
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [badge, if (hasPayment) indicators]),
                      const SizedBox(height: 10),
                      SizedBox(
                          width: double.infinity,
                          child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: amount)),
                    ]);
              }
              return Row(children: [
                Flexible(child: badge),
                if (hasPayment) ...[
                  const SizedBox(width: 10),
                  Flexible(child: indicators),
                ],
                const SizedBox(width: 12),
                Expanded(
                    child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: amount))
              ]);
            }),
          ]),
        ),
      ),
    );
  }
}
