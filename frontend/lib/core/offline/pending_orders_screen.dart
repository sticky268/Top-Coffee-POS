import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:top_coffee_pos/core/widgets/page_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../network/api_exceptions.dart';
import '../widgets/receipt_action_buttons.dart';
import 'hold_summary.dart';
import 'order_outbox.dart';
import 'order_sync.dart';
import 'order_sync_summary.dart';

class PendingOrdersScreen extends ConsumerStatefulWidget {
  const PendingOrdersScreen({super.key});
  @override
  ConsumerState<PendingOrdersScreen> createState() =>
      _PendingOrdersScreenState();
}

class _PendingOrdersScreenState extends ConsumerState<PendingOrdersScreen> {
  bool _busy = false;

  Future<void> _sync({PendingOrder? order}) async {
    final selected = ref.read(orderScopeProvider);
    if (_busy || selected == null) return;
    if (order != null &&
        (order.userId != selected.userId ||
            order.branchId != selected.branchId)) {
      return;
    }
    setState(() => _busy = true);
    try {
      if (order != null) await ref.read(orderOutboxProvider).retry(order);
      if (ref.read(orderScopeProvider) != selected) return;
      await ref.read(orderSyncProvider).sync();
      if (!mounted || ref.read(orderScopeProvider) != selected) return;
      final saved = await ref
          .read(orderOutboxProvider)
          .list(selected.userId, selected.branchId);
      if (!mounted || ref.read(orderScopeProvider) != selected) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(OrderSyncSummary.fromOrders(saved).description)),
      );
    } catch (error) {
      if (mounted && ref.read(orderScopeProvider) == selected) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is ApiException
                  ? error.message
                  : context.tr('Could not confirm saved orders. Keep them and try again.'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reviewHold(PendingOrder order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(context.tr('Retry this hold?')),
        scrollable: true,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_deviceTime(order.createdAt)),
            HoldSummary(order: order),
            Text(context.tr(
                'Another request targets this table. Retrying can open a live order. Check the table and items before continuing.')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(context.tr('Keep pending'))),
          FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(context.tr('Retry this hold'))),
        ],
      ),
    );
    if (mounted && confirmed == true) await _sync(order: order);
  }

  String _deviceTime(DateTime value) =>
      DateFormat.yMMMd().add_jm().format(value.toLocal());

  Widget _summary(List<PendingOrder> orders) {
    final summary = OrderSyncSummary.fromOrders(orders);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              summary.needsAttention
                  ? context.tr('Saved on this device · action needed')
                  : context.tr('Saved orders confirmed'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(summary.description),
            Text('${summary.confirmed} confirmed by server'),
            if (summary.latestConfirmation != null)
              Text(
                'Last order confirmed (device time): '
                '${_deviceTime(summary.latestConfirmation!)}',
              ),
            if (summary.needsAttention) ...[
              const SizedBox(height: 8),
              const Text(
                'These orders remain on this device. Automatic sync runs while '
                'the signed-in app is open. Orders needing review require your '
                'attention; Sync now does not retry them automatically.',
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _order(PendingOrder order, List<PendingOrder> saved) {
    final total = num.tryParse('${order.payload['expected_total']}');
    final table = order.payload['table_id'];

    final hold = order.endpoint == '/orders/hold' && order.status != 'synced';
    final sameTable = hold &&
        table != null &&
        saved.any((other) =>
            other.uuid != order.uuid &&
            other.branchId == order.branchId &&
            other.userId == order.userId &&
            other.endpoint == order.endpoint &&
            other.status != 'synced' &&
            other.payload['table_id'] == table);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              order.status == 'synced' && order.orderId != null
                  ? 'Order #${order.orderId}'
                  : context.tr('Saved order'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              order.status == 'synced'
                  ? context.tr('Confirmed by server')
                  : order.status == 'review'
                      ? context.tr('Needs review')
                      : order.status == 'pending'
                          ? context.tr('Waiting for connection')
                          : context.tr('Needs review'),
            ),
            if (order.status != 'synced')
              Text(context
                  .tr('Saved on this device; completion is not confirmed.')),
            Text('Saved (device time): ${_deviceTime(order.createdAt)}'),
            if (total != null && total.isFinite)
              Text(
                'Reviewed total: '
                '${NumberFormat.currency(symbol: '\$').format(total)}',
              ),
            if (hold) ...[
              HoldSummary(order: order),
              if (sameTable)
                Text(
                    context.tr(
                        'Another hold is waiting for this table. Check both before retrying.'),
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            if (order.error != null) Text('Last attempt: ${order.error}'),
            if (order.status == 'review')
              TextButton(
                onPressed: _busy
                    ? null
                    : () =>
                        sameTable ? _reviewHold(order) : _sync(order: order),
                child: Text(context.tr('Retry original request')),
              ),
            if (order.status == 'synced' && order.orderId != null) ...[
              TextButton(
                onPressed: () => context.go('/orders/${order.orderId}'),
                child: Text(context.tr('Open order')),
              ),
              if (order.endpoint == '/orders')
                ReceiptActionButtons(orderId: order.orderId!),
            ],
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(context.tr('Request details')),
              children: [
                SelectableText('Reference: ${order.uuid}'),
                Text('Request: ${order.endpoint}'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(pendingOrdersProvider);
    return Scaffold(
      appBar: PageAppBar(
        title: Text(context.tr('Pending Orders')),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => _sync(),
            child: Text(context.tr(_busy ? 'Syncing…' : 'Sync now')),
          ),
        ],
      ),
      body: orders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.tr(
                      'Could not read saved orders. Keep the app data on this device and try again.'),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(pendingOrdersProvider),
                  child: Text(context.tr('Retry loading')),
                ),
              ],
            ),
          ),
        ),
        data: (saved) => saved.isEmpty
            ? Center(
                child: Text(
                  context.tr('No orders saved on this device for this branch.'),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _summary(saved),
                  const SizedBox(height: 16),
                  Text(
                    context.tr(
                        'Orders awaiting confirmation are not completed sales. Keep them until the server confirms them. Review errors before collecting or refunding payment.'),
                  ),
                  const SizedBox(height: 16),
                  for (final order in saved) _order(order, saved),
                ],
              ),
      ),
    );
  }
}
