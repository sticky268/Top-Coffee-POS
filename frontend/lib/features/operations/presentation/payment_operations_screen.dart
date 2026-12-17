import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:top_coffee_pos/core/widgets/page_app_bar.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/page_content.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/branch/current_branch_provider.dart';
import '../../../core/network/api_exceptions.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/application/auth_state.dart';
import '../data/operations_repository.dart';
import 'operation_form.dart';
import '../../auth/presentation/manager_pin_prompt.dart';

class PaymentOperationsScreen extends ConsumerStatefulWidget {
  const PaymentOperationsScreen({super.key, required this.orderId});
  final int orderId;
  @override
  ConsumerState<PaymentOperationsScreen> createState() =>
      _PaymentOperationsScreenState();
}

class _PaymentOperationsScreenState
    extends ConsumerState<PaymentOperationsScreen> {
  Map<String, dynamic>? _data;
  String? _error;
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    final generation = ++_generation;
    if (mounted) {
      setState(() {
        _data = null;
        _error = null;
      });
    }
    try {
      final data = await ref
          .read(operationsRepositoryProvider)
          .get('/orders/${widget.orderId}/financials');
      if (mounted && generation == _generation) {
        setState(() => _data = Map<String, dynamic>.from(data as Map));
      }
    } catch (e) {
      if (mounted && generation == _generation) {
        setState(() => _error = e is ApiException ? e.message : '$e');
      }
    }
  }

  Future<void> _action(bool refund) async {
    final branch = ref.read(currentBranchProvider)?.id;
    await showOperationForm(
      context,
      title: refund ? context.tr('Refund payment') : context.tr('Additional charge'),
      explanation: refund
          ? 'Consumed keeps stock unchanged. Restock or wastage applies only to a first, full-sale refund. Cash refunds require your open shift. This records the refund; any card/QR provider refund must also be completed separately.'
          : 'Record a charge correction with a reason. For extra products, create a new sale so their stock usage is recorded. Card/QR payment is recorded by the cashier, not verified by a bank.',
      fields: [
        const OperationField('amount', 'Amount', number: true),
        if (refund)
          const OperationField(
            'inventory_disposition',
            'Ingredient handling',
            options: ['consumed', 'restock', 'wastage'],
            optionLabels: {
              'consumed': 'Keep stock unchanged',
              'restock': 'Return ingredients to stock',
              'wastage': 'Record ingredients as wasted',
            },
          )
        else ...[
          const OperationField(
            'method',
            'Payment method',
            options: ['cash', 'card', 'qr'],
            optionLabels: {'cash': 'Cash', 'card': 'Card', 'qr': 'QR'},
          ),
          const OperationField(
            'tendered',
            'Cash received (cash only)',
            number: true,
            optional: true,
          ),
        ],
        const OperationField('reason', 'Reason'),
      ],
      save: (values) async {
        if (ref.read(currentBranchProvider)?.id != branch) {
          throw const AuthException('Branch changed.');
        }
        final pin = refund
            ? await requestManagerPin(context, ref, action: 'Approve refund')
            : '';
        if (pin == null) {
          throw const AuthException(
            'Refund approval cancelled. No request was sent.',
          );
        }
        if (ref.read(currentBranchProvider)?.id != branch) {
          throw const AuthException('Branch changed.');
        }
        final repo = ref.read(operationsRepositoryProvider);
        final path =
            '/orders/${widget.orderId}/${refund ? 'refund' : 'additional-charge'}';
        if (pin.isEmpty) {
          await repo.write(path, values);
        } else {
          await repo.write(path, values, managerPin: pin);
        }
      },
    );
    if (mounted) {
      ref.invalidate(shiftsProvider);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(currentBranchProvider, (old, next) {
      if (old?.id != next?.id) _load();
    });
    final auth = ref.watch(authControllerProvider);
    final canAdjust = auth is AuthAuthenticated &&
        auth.user.hasPermission('orders.refund') &&
        (!auth.user.requireManagerPin || auth.user.canApproveCheckout);
    final money = NumberFormat.currency(symbol: '\$');
    return Scaffold(
      appBar: PageAppBar(
        title: Text(context.tr('Payment History')),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
            tooltip: context.tr('Refresh'),
          ),
        ],
      ),
      body: PageContent(
        maxWidth: 1000,
        child: _error != null
            ? Center(child: Text(context.tr(_error!)))
            : _data == null
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                  '${context.tr('Paid')}: ${money.format(_data!['paid'])}'),
                              Text(
                                  '${context.tr('Refunded')}: ${money.format(_data!['refunded'])}'),
                              Text(
                                  '${context.tr('Net paid')}: ${money.format(_data!['net_paid'])}'),
                              const SizedBox(height: 12),
                              if (canAdjust)
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    OutlinedButton(
                                      onPressed: () => _action(true),
                                      child: Text(context.tr('Refund')),
                                    ),
                                    FilledButton(
                                      onPressed: () => _action(false),
                                      child:
                                          Text(context.tr('Additional charge')),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                      for (final payment in _data!['payments'] as List)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  '${payment['method']} · ${money.format(num.parse('${payment['amount']}'))} · ${payment['status']}',
                                ),
                                Text(
                                  'Verification: ${payment['verification'] ?? 'cashier_recorded'}',
                                ),
                                for (final refund in payment['refunds'] as List)
                                  Text(
                                    'Refund ${money.format(num.parse('${refund['amount']}'))} · ${refund['inventory_disposition']} · ${refund['reason']}',
                                  ),
                              ],
                            ),
                          ),
                        ),
                      Text(
                        context.tr(
                            'A manager must sign in and use their own PIN for protected refunds. Pending corrections are retained in Daily Operations if confirmation is interrupted.'),
                      ),
                    ],
                  ),
      ),
    );
  }
}
