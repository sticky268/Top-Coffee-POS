import 'package:flutter/material.dart';

import '../../../../core/l10n/messages.dart';
import '../../../../core/widgets/app_status_badge.dart';
import 'order_status_helpers.dart';

AppStatusBadge orderBadge(BuildContext context, String status) {
  final (tone, icon) = switch (status) {
    'held' => (AppStatusTone.neutral, Icons.pause_circle_outline_rounded),
    'new' => (AppStatusTone.warning, Icons.fiber_new_outlined),
    'preparing' => (AppStatusTone.info, Icons.schedule_rounded),
    'ready' => (AppStatusTone.ready, Icons.room_service_outlined),
    'completed' => (AppStatusTone.success, Icons.check_circle_outline_rounded),
    'cancelled' => (AppStatusTone.error, Icons.cancel_outlined),
    _ => (AppStatusTone.neutral, null),
  };
  return AppStatusBadge(
      label: icon == null ? status : context.tr(orderStatusLabel(status)),
      tone: tone,
      icon: icon);
}

AppStatusBadge paymentStatusBadge(BuildContext context, String status) {
  final (label, tone) = switch (status) {
    'completed' => ('Completed', AppStatusTone.success),
    'pending' => ('Pending', AppStatusTone.warning),
    'failed' => ('Failed', AppStatusTone.error),
    'refunded' => ('Refunded', AppStatusTone.plum),
    _ => (null, AppStatusTone.neutral),
  };
  return AppStatusBadge(
      label: label == null ? status : context.tr(label),
      tone: tone,
      compact: true);
}

String methodText(BuildContext context, String method) => switch (method) {
      'cash' ||
      'card' ||
      'qr' ||
      'split' =>
        context.tr(paymentMethodLabel(method)),
      _ => method,
    };

AppStatusBadge methodBadge(BuildContext context, String method) {
  final (tone, icon) = switch (method) {
    'cash' => (AppStatusTone.success, Icons.payments_outlined),
    'qr' => (AppStatusTone.info, Icons.qr_code_rounded),
    'card' => (AppStatusTone.plum, Icons.credit_card_rounded),
    'split' => (AppStatusTone.ready, Icons.call_split_rounded),
    _ => (AppStatusTone.neutral, null),
  };
  return AppStatusBadge(
      label: methodText(context, method),
      tone: tone,
      icon: icon,
      compact: true);
}

/// Count payment records before deduplicating the history summary.
/// A legacy aggregate may be the only available payment information.
class PaymentIndicators extends StatelessWidget {
  const PaymentIndicators({super.key, required this.methods, this.fallback});
  final Iterable<String> methods;
  final String? fallback;

  @override
  Widget build(BuildContext context) {
    final entries = methods.where((m) => m.trim().isNotEmpty).toList();
    final split =
        entries.length > 1 || entries.contains('split') || fallback == 'split';
    if (entries.isEmpty && fallback != null && fallback!.trim().isNotEmpty) {
      entries.add(fallback!);
    }
    final parts = entries.toSet()..remove('split');
    if (!split && parts.isEmpty) return const SizedBox.shrink();
    if (!split) return methodBadge(context, parts.single);
    return Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          methodBadge(context, 'split'),
          if (parts.isNotEmpty)
            Text(parts.map((m) => methodText(context, m)).join(' + '),
                style: Theme.of(context).textTheme.labelMedium),
        ]);
  }
}
