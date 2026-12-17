import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:top_coffee_pos/core/widgets/page_app_bar.dart';
import '../../auth/presentation/manager_pin_prompt.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/page_content.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/branch/current_branch_provider.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../core/offline/order_sync.dart';
import '../../../core/offline/order_sync_summary.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/application/auth_state.dart';
import '../data/operations_repository.dart';
import '../../inventory/domain/inventory_models.dart';
import 'operation_form.dart';
import 'operation_display.dart';

class OperationsScreen extends ConsumerStatefulWidget {
  const OperationsScreen({
    super.key,
    this.initialSection,
    this.initialShiftId,
    this.initialDifferencesOnly = false,
  });
  final String? initialSection;
  final int? initialShiftId;
  final bool initialDifferencesOnly;
  @override
  ConsumerState<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends ConsumerState<OperationsScreen> {
  String _section = 'Shifts';
  bool _differencesOnly = false;
  int _days = 1;
  bool _compare = false;
  List<Map<String, dynamic>> _comparisons = [];
  dynamic _data;
  List<Map<String, dynamic>> _pending = [];
  String? _error;
  bool _loading = true;
  bool _pendingBusy = false;
  int? _shiftFilterId;
  int _generation = 0;
  final _money = NumberFormat.currency(symbol: '\$');

  @override
  void initState() {
    super.initState();
    _section =
        widget.initialSection == 'Owner report' ? 'Owner report' : 'Shifts';
    _differencesOnly = widget.initialDifferencesOnly;
    _shiftFilterId = widget.initialShiftId;
    Future.microtask(_load);
  }

  Future<void> _load() async {
    final generation = ++_generation;
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
        _data = null;
        _pending = [];
        _comparisons = [];
      });
    }
    if (ref.read(currentBranchProvider) == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final repo = ref.read(operationsRepositoryProvider);
      final saved = await repo.pending();
      if (mounted && generation == _generation) {
        setState(() => _pending = saved);
      }
      final now = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final start = DateFormat(
        'yyyy-MM-dd',
      ).format(DateTime.now().subtract(Duration(days: _days - 1)));
      final path = switch (_section) {
        'Stock counts' => '/ingredients',
        'Availability' => '/products/availability',
        'Owner report' => '/reports/operations',
        _ => '/shifts',
      };
      final data = await repo.get(
        path,
        query: _section == 'Owner report'
            ? {'date_from': start, 'date_to': now}
            : _section == 'Shifts' && _shiftFilterId != null
                ? {'shift_id': _shiftFilterId}
                : {},
      );
      final comparisons = <Map<String, dynamic>>[];
      final auth = ref.read(authControllerProvider);
      if (_section == 'Owner report' && _compare && auth is AuthAuthenticated) {
        for (final branch in auth.user.branches) {
          final values = await repo.get(
            '/reports/operations',
            branchId: branch.id,
            query: {'date_from': start, 'date_to': now},
          );
          comparisons.add({
            'branch': branch.name,
            ...Map<String, dynamic>.from(values as Map),
          });
        }
      }
      final pending = await repo.pending();
      if (mounted && generation == _generation) {
        setState(() {
          _data = data;
          _comparisons = comparisons;
          _pending = pending;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted && generation == _generation) {
        setState(() {
          _error = e is ApiException ? e.message : e.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _form(
    String title,
    String path,
    List<OperationField> fields, {
    Map<String, dynamic> extra = const {},
    String? explanation,
    num? expectedCash,
  }) async {
    final selected = ref.read(currentBranchProvider)?.id;
    await showOperationForm(
      context,
      title: title,
      fields: fields,
      explanation: explanation,
      expectedCash: expectedCash,
      expectedStock: extra['expected_stock'] as num?,
      save: (values) async {
        if (ref.read(currentBranchProvider)?.id != selected) {
          throw const AuthException('Branch changed. Reopen this action.');
        }
        await ref.read(operationsRepositoryProvider).write(path, {
          ...extra,
          ...values,
        });
      },
    );
    if (mounted) {
      ref.invalidate(shiftsProvider);
      await _load();
    }
  }

  Widget _card(String title, List<Widget> children,
          {IconData? icon, String? status}) =>
      Card(
        margin: const EdgeInsets.only(bottom: 14),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
              color: Theme.of(context)
                  .colorScheme
                  .outlineVariant
                  .withValues(alpha: .55)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                if (icon != null) ...[
                  CircleAvatar(
                      radius: 17,
                      backgroundColor: Theme.of(context)
                          .colorScheme
                          .primary
                          .withValues(alpha: .12),
                      child: Icon(icon,
                          color: Theme.of(context).colorScheme.primary,
                          size: 19)),
                  const SizedBox(width: 10),
                ],
                Expanded(
                    child: Text(context.tr(title),
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700))),
                if (status != null)
                  Flexible(
                      child: Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                            color: status == 'Open'
                                ? _movementColor(true).withValues(alpha: .14)
                                : Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(14)),
                        child: Text(context.tr(status),
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(
                                    color: status == 'Open'
                                        ? _movementColor(true)
                                        : null,
                                    fontWeight: FontWeight.w700))),
                  )),
              ]),
              const SizedBox(height: 12),
              ...children,
            ],
          ),
        ),
      );
  Widget _value(String label, Object? value, {Color? color}) {
    final theme = Theme.of(context);
    final caption = Text(context.tr(label),
        style: theme.textTheme.bodyMedium
            ?.copyWith(color: theme.colorScheme.onSurfaceVariant));
    final amount = Text(
        value == null ? context.tr('Unavailable') : context.tr('$value'),
        style: theme.textTheme.titleSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()]));
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: LayoutBuilder(builder: (_, constraints) {
          if (constraints.maxWidth < 270 ||
              MediaQuery.textScalerOf(context).scale(14) > 19) {
            return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [caption, amount]);
          }
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(flex: 5, child: caption),
            const SizedBox(width: 12),
            Flexible(
                flex: 4,
                child: Align(alignment: Alignment.centerRight, child: amount)),
          ]);
        }));
  }

  Widget _highlight(String label, String value) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            colors.primaryContainer,
            Color.alphaBlend(
                colors.primary.withValues(alpha: .12), colors.primaryContainer)
          ]),
          borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(context.tr(label),
            style: theme.textTheme.labelLarge
                ?.copyWith(color: colors.onPrimaryContainer)),
        const SizedBox(height: 4),
        Text(value,
            style: theme.textTheme.headlineSmall?.copyWith(
                color: colors.onPrimaryContainer, fontWeight: FontWeight.bold)),
      ]),
    );
  }

  Widget _closedCash(Map<String, dynamic> shift) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final delta = num.tryParse('${shift['difference']}');
    final balanced =
        delta != null && delta.isFinite && (delta * 100).round() == 0;
    final accent = balanced
        ? (theme.brightness == Brightness.dark
            ? const Color(0xff8ad8c2)
            : const Color(0xff126351))
        : colors.error;
    Widget amount(String label, dynamic raw) =>
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr(label),
              style: theme.textTheme.labelMedium
                  ?.copyWith(color: colors.onSurfaceVariant)),
          const SizedBox(height: 4),
          Text(raw == null ? context.tr('Unavailable') : _cash(raw),
              style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()])),
        ]);
    final expected = amount('Expected drawer cash',
        shift['expected_cash'] ?? shift['live_expected_cash']);
    final counted = amount('Counted cash', shift['counted_cash']);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: colors.surfaceContainerHighest.withValues(alpha: .38),
          borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LayoutBuilder(builder: (_, box) {
          if (box.maxWidth < MediaQuery.textScalerOf(context).scale(260)) {
            return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [expected, const SizedBox(height: 10), counted]);
          }
          return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: expected),
            const SizedBox(width: 10),
            Expanded(child: counted)
          ]);
        }),
        const Divider(height: 22),
        Row(children: [
          Icon(balanced ? Icons.check_circle_outline : Icons.error_outline,
              color: accent, size: 18),
          const SizedBox(width: 8),
          Expanded(
              child: Text(
                  cashDifferenceDescription(shift['difference'],
                      translate: context.tr),
                  style: theme.textTheme.labelLarge?.copyWith(color: accent))),
        ]),
      ]),
    );
  }

  String _query = '';
  Widget _catalog(Widget Function(Map<String, dynamic>) item) {
    final matches = (_data as List).cast<Map<String, dynamic>>().where((row) =>
        '${row['name']}'.toLowerCase().contains(_query.trim().toLowerCase()));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextFormField(
        key: ValueKey(_section),
        initialValue: _query,
        onChanged: (value) => setState(() => _query = value),
        decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            labelText: context.tr(_section == 'Stock counts'
                ? 'Search ingredients...'
                : 'Search products')),
      ),
      const SizedBox(height: 14),
      if (matches.isEmpty)
        Container(
            decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(18)),
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
            child: Column(children: [
              Icon(
                  _query.trim().isEmpty
                      ? (_section == 'Stock counts'
                          ? Icons.inventory_2_outlined
                          : Icons.local_cafe_outlined)
                      : Icons.search_off,
                  size: 32,
                  color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 10),
              Text(
                  context.tr(_query.trim().isNotEmpty
                      ? 'No matching records.'
                      : _section == 'Stock counts'
                          ? 'No ingredients yet'
                          : 'No products yet'),
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center),
            ])),
      for (final row in matches) item(row),
    ]);
  }

  String _cash(dynamic value) => _money.format(num.tryParse('$value') ?? 0);

  Widget _shifts(AuthAuthenticated auth) {
    final list = (_data as List).cast<Map<String, dynamic>>();
    final shown = _differencesOnly
        ? list
            .where(
              (s) =>
                  s['status'] == 'closed' &&
                  ((num.tryParse('${s['difference']}') ?? 0).abs() >= 0.005) &&
                  s['reviewed_at'] == null,
            )
            .toList()
        : list;
    bool isCurrent(Map<String, dynamic> s) =>
        s['user_id'] == auth.user.id && s['status'] == 'open';
    final pendingOrders = ref.watch(pendingOrdersProvider).asData?.value;
    final syncSummary = pendingOrders == null
        ? null
        : OrderSyncSummary.fromOrders(pendingOrders);
    final closeSafe =
        syncSummary != null && !syncSummary.hasUnconfirmed && _pending.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_shiftFilterId != null)
          TextButton.icon(
            onPressed: () {
              setState(() {
                _shiftFilterId = null;
                _differencesOnly = false;
              });
              _load();
            },
            icon: const Icon(Icons.list),
            label: Text(context.tr('Show all shifts')),
          ),
        if (_shiftFilterId == null &&
            !list.any(isCurrent) &&
            (auth.user.hasPermission('orders.create') ||
                auth.user.hasPermission('orders.refund')))
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 58),
              padding: const EdgeInsets.fromLTRB(12, 10, 18, 10),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(17)),
            ),
            onPressed: () => _form('Open shift', '/shifts', const [
              OperationField(
                'opening_cash',
                'Opening cash',
                initial: '0',
                number: true,
              ),
            ]),
            child: Row(children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .onPrimary
                      .withValues(alpha: .11),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Padding(
                    padding: EdgeInsets.all(9),
                    child: Icon(Icons.lock_open_rounded, size: 20)),
              ),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(context.tr('Open shift'),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700))),
              const Icon(Icons.arrow_forward_rounded, size: 21),
            ]),
          ),
        if (auth.user.hasPermission('reports.view'))
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            title: Text(context.tr('Unreviewed differences only'),
                style: Theme.of(context).textTheme.bodyMedium),
            value: _differencesOnly,
            onChanged: (value) => setState(() => _differencesOnly = value),
          ),
        for (final shift in shown
            .where(isCurrent)
            .followedBy(shown.where((s) => !isCurrent(s))))
          _card(
              'Shift #${shift['id']}',
              [
                _value('Cashier', shiftCashierName(shift, auth.user)),
                _value(
                  'Opened (device time)',
                  operationDeviceTime(shift['created_at']),
                ),
                if (shift['status'] == 'open')
                  _drawerBalance(shift)
                else if (shift['status'] != 'closed')
                  _highlight(
                      'Expected drawer cash',
                      _cash(shift['expected_cash'] ??
                          shift['live_expected_cash'])),
                if (shift['status'] == 'closed') ...[
                  _closedCash(shift),
                  _value(
                    'Closed (device time)',
                    operationDeviceTime(shift['closed_at']),
                  ),
                  if (shift['closing_reason'] != null)
                    _value('Closing note', shift['closing_reason']),
                  _value(
                    'Review',
                    shift['reviewed_at'] == null
                        ? 'Awaiting manager review'
                        : 'Reviewed',
                  ),
                  if (auth.user.hasPermission('reports.view') &&
                      shift['reviewed_at'] == null)
                    OutlinedButton.icon(
                      icon: const Icon(Icons.fact_check_outlined),
                      onPressed: () => _form(
                        'Review shift',
                        '/shifts/${shift['id']}/review',
                        const [],
                        explanation:
                            'Check the expected cash breakdown, recorded cash movements and closing note before confirming review.',
                      ),
                      label: Text(context.tr('Confirm review')),
                    ),
                ],
                if (!isCurrent(shift)) _cashBreakdown(shift, auth),
                if (isCurrent(shift)) ...[
                  const SizedBox(height: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: [
                      LayoutBuilder(builder: (context, box) {
                        final stack = box.maxWidth <
                            MediaQuery.textScalerOf(context).scale(282);
                        return Wrap(spacing: 8, runSpacing: 8, children: [
                          for (final (type, label, icon) in const [
                            ('in', 'Add cash', Icons.add_rounded),
                            ('out', 'Remove cash', Icons.remove_rounded),
                          ])
                            SizedBox(
                              width:
                                  stack ? box.maxWidth : (box.maxWidth - 8) / 2,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 62),
                                  foregroundColor: _movementColor(type == 'in'),
                                  backgroundColor: _movementColor(type == 'in')
                                      .withValues(alpha: .09),
                                  side: BorderSide(
                                      color: _movementColor(type == 'in')
                                          .withValues(alpha: .27)),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(15)),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 10),
                                ),
                                icon: CircleAvatar(
                                  radius: 13,
                                  backgroundColor: _movementColor(type == 'in')
                                      .withValues(alpha: .16),
                                  child: Icon(icon,
                                      size: 19,
                                      color: _movementColor(type == 'in')),
                                ),
                                label: Text(context.tr(label),
                                    textAlign: TextAlign.center),
                                onPressed: () => _form(
                                  label,
                                  '/shifts/${shift['id']}/movements',
                                  const [
                                    OperationField('amount', 'Amount',
                                        number: true),
                                    OperationField('reason', 'Reason'),
                                  ],
                                  extra: {'type': type},
                                ),
                              ),
                            ),
                        ]);
                      }),
                      _cashBreakdown(shift, auth),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 50),
                        ),
                        icon: const Icon(Icons.lock_outline_rounded),
                        onPressed: !closeSafe
                            ? null
                            : () => _form(
                                  'Close shift',
                                  '/shifts/${shift['id']}/close',
                                  const [
                                    OperationField(
                                      'counted_cash',
                                      'Counted cash',
                                      number: true,
                                    ),
                                    OperationField(
                                      'reason',
                                      'Explain any difference',
                                      optional: true,
                                    ),
                                  ],
                                  expectedCash: num.tryParse(
                                    '${shift['expected_cash'] ?? shift['live_expected_cash']}',
                                  ),
                                  explanation:
                                      'Count the cash in the drawer. Compare it with the expected amount below; explain any shortage or overage. The server checks the final balance when you confirm.',
                                ),
                        label: Text(context.tr('Close shift')),
                      ),
                    ],
                  ),
                  if (!closeSafe) ...[
                    const SizedBox(height: 8),
                    Text(
                      syncSummary == null
                          ? context.tr('Check saved orders before closing. Their status is not available yet.')
                          : syncSummary.hasUnconfirmed
                              ? '${syncSummary.description}. Resolve these before closing.'
                              : 'Resolve the ${_pending.length} saved operations below before closing.',
                    ),
                    TextButton.icon(
                      onPressed: () => context.go('/pending-orders'),
                      icon: const Icon(Icons.cloud_upload_outlined),
                      label: Text(context.tr('View saved orders')),
                    ),
                  ],
                ],
              ],
              icon: Icons.account_balance_wallet_outlined,
              status: switch (shift['status']) {
                'closed' => 'Closed',
                'open' => 'Open',
                _ => '${shift['status']}',
              }),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              _differencesOnly
                  ? context.tr('No unreviewed cash differences in these shifts.')
                  : context.tr('No shifts for this branch yet.'),
            ),
          ),
      ],
    );
  }

  Color _movementColor(bool incoming) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (incoming) {
      return dark ? const Color(0xff91e3c9) : const Color(0xff095945);
    }
    return dark ? const Color(0xffffb397) : const Color(0xff913921);
  }

  Widget _drawerBalance(Map<String, dynamic> shift) => _moneyPanel(
      'Expected drawer cash',
      shift['expected_cash'] ?? shift['live_expected_cash'],
      Icons.payments_outlined);

  Widget _moneyPanel(String label, dynamic amount, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff245851), Color(0xff123633)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x337ddfc2)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: const Color(0xffc2e8dc), size: 18),
          const SizedBox(width: 8),
          Expanded(
              child: Text(context.tr(label),
                  style: const TextStyle(
                      color: Color(0xffd1ece4),
                      fontSize: 14,
                      fontWeight: FontWeight.w500))),
        ]),
        const SizedBox(height: 6),
        Text(amount == null ? context.tr('Unavailable') : _cash(amount),
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: Colors.white,
                fontFeatures: const [FontFeature.tabularFigures()])),
      ]),
    );
  }

  Widget _cashBreakdown(
    Map<String, dynamic> shift,
    AuthAuthenticated auth,
  ) =>
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: Text(context.tr('Cash breakdown'),
            style: Theme.of(context).textTheme.titleSmall),
        children: [
          _value('Opening cash', _cash(shift['opening_cash'])),
          _value('Plus cash sales', _cash(shift['cash_sales'])),
          _value('Minus cash refunds', _cash(shift['cash_refunds'])),
          _value('Plus cash added', _cash(shift['cash_in'])),
          _value('Minus cash removed', _cash(shift['cash_out'])),
          if ((shift['cash_refund_orders'] as List?)?.isNotEmpty == true) ...[
            const Divider(),
            Text(context.tr('Cash refunds taken from this shift')),
            for (final refund in shift['cash_refund_orders'] as List)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Order #${refund['order_id']} · ${_cash(refund['amount'])} cash refund',
                ),
                subtitle: Text(
                  '${refund['reason'] ?? 'Reason not recorded'} · '
                  '${operationDeviceTime(refund['created_at'])} (device time)',
                ),
                trailing: auth.user.hasPermission('orders.view')
                    ? const Icon(Icons.chevron_right)
                    : null,
                onTap: auth.user.hasPermission('orders.view')
                    ? () =>
                        context.push('/orders/${refund['order_id']}/financials')
                    : null,
              ),
          ],
          if ((shift['movements'] as List?)?.isNotEmpty == true) ...[
            const Divider(),
            Text(context.tr('Recorded cash movements')),
            for (final movement in shift['movements'] as List)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${movement['type'] == 'in' ? 'Cash added' : 'Cash removed'} '
                  '· ${_cash(movement['amount'])}',
                ),
                subtitle: Text(
                  '${movement['reason'] ?? 'No reason recorded'}\n'
                  '${operationDeviceTime(movement['created_at'])} (device time)',
                ),
              ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Check cash refunds and cash movements above against the drawer count. '
              'Saved orders on this device may still be unconfirmed and do not prove payment.',
            ),
          ),
          if (auth.user.hasPermission('orders.view') ||
              auth.user.hasPermission('orders.create'))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.cloud_upload_outlined),
              title: Text(context.tr('Review saved and unresolved orders')),
              subtitle: Text(
                context.tr('This account and branch on this device; not necessarily this shift.'),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/pending-orders'),
            ),
        ],
      );

  Future<void> _retryOperation(Map<String, dynamic> operation) async {
    if (_pendingBusy) return;
    setState(() => _pendingBusy = true);
    try {
      final needsPin = RegExp(
        r'^/orders/\d+/refund$',
      ).hasMatch('${operation['path']}');
      final pin = needsPin
          ? await requestManagerPin(
              context,
              ref,
              action: 'Confirm saved refund',
            )
          : '';
      if (pin == null || !mounted) return;
      final repo = ref.read(operationsRepositoryProvider);
      if (pin.isEmpty) {
        await repo.retry(operation);
      } else {
        await repo.retry(operation, managerPin: pin);
      }
      ref.invalidate(shiftsProvider);
      if (mounted) await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is ApiException
                  ? error.message
                  : context.tr('Could not confirm this action. Keep it and try again.'),
            ),
          ),
        );
        await _load();
      }
    } finally {
      if (mounted) setState(() => _pendingBusy = false);
    }
  }

  Future<void> _dismissOperation(Map<String, dynamic> operation) async {
    if (_pendingBusy) return;
    setState(() => _pendingBusy = true);
    try {
      await ref.read(operationsRepositoryProvider).dismissRejected(operation);
      if (mounted) await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is ApiException
                  ? error.message
                  : context.tr('Could not dismiss this rejected action. Try again.'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _pendingBusy = false);
    }
  }

  Widget _savedOperation(Map<String, dynamic> operation) =>
      _card('Saved action · ${savedOperationTitle(operation)}', [
        for (final detail in savedOperationDetails(operation)) Text(detail),
        Text(
          operation['rejected'] == true
              ? 'The server confirmed that this action was rejected. '
                  'Review the reason before retrying or dismissing it.'
              : 'Saved on this device; the result is not confirmed. '
                  'Retry this original action to check its result safely.',
        ),
        if (operation['error'] != null) Text('${operation['error']}'),
        TextButton(
          onPressed: _pendingBusy ? null : () => _retryOperation(operation),
          child: Text(context.tr('Retry original action')),
        ),
        if (operation['rejected'] == true)
          TextButton(
            onPressed: _pendingBusy ? null : () => _dismissOperation(operation),
            child: Text(context.tr('Dismiss rejected action')),
          ),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text(context.tr('Request details')),
          children: [
            SelectableText('Reference: ${operation['uuid']}'),
            Text('Request: ${operation['path']}'),
          ],
        ),
      ]);

  Widget _metric(String label, String value, IconData icon, Color accent) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: accent.withValues(alpha: .09),
        border: Border.all(color: accent.withValues(alpha: .23)),
      ),
      child: Row(children: [
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr(label),
              style: theme.textTheme.labelLarge
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 4),
          Text(value,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700, color: accent)),
        ])),
        const SizedBox(width: 8),
        Icon(icon, size: 24, color: accent),
      ]),
    );
  }

  Widget _stock(AuthAuthenticated auth) => _catalog((ingredient) {
        final unit = (ingredient['unit'] as Map?)?['abbreviation'] ?? '';
        final low = ingredient['is_low_stock'] == true;
        final accent = _movementColor(!low);
        return _card(
            '${ingredient['name']}',
            [
              _metric(
                  'Recorded stock',
                  '${ingredient['current_stock']} $unit'.trim(),
                  low ? Icons.warning_amber_rounded : Icons.inventory_outlined,
                  accent),
              if (auth.user.hasPermission('inventory.adjust')) ...[
                const SizedBox(height: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 48)),
                      icon: const Icon(Icons.playlist_add_check_rounded),
                      onPressed: () => _form(
                        'Count ${ingredient['name']}',
                        '/stock/count',
                        const [
                          OperationField(
                            'counted_stock',
                            'Actual counted quantity',
                            number: true,
                          ),
                          OperationField('reason', 'Count note'),
                          OperationField(
                            'unit_cost',
                            'Unit cost (optional stock valuation)',
                            number: true,
                            optional: true,
                          ),
                        ],
                        extra: {
                          'ingredient_id': ingredient['id'],
                          'expected_stock': num.parse(
                            '${ingredient['current_stock']}',
                          ),
                        },
                        explanation:
                            'Quantity is in $unit. If stock changes during counting, refresh and recount.',
                      ),
                      label: Text(context.tr('Count stock')),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48)),
                      icon: const Icon(Icons.swap_horiz_rounded),
                      onPressed: () => _transfer(ingredient),
                      label: Text(context.tr('Transfer to branch')),
                    ),
                  ],
                ),
              ],
            ],
            status: low ? 'Low Stock' : null,
            icon: Icons.inventory_2_outlined);
      });

  Future<void> _transfer(Map<String, dynamic> source) async {
    final auth = ref.read(authControllerProvider);
    if (auth is! AuthAuthenticated) return;
    final current = ref.read(currentBranchProvider)?.id;
    final destinations =
        auth.user.branches.where((b) => b.id != current).toList();
    if (destinations.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('You need access to another branch to transfer stock.')),
        ),
      );
      return;
    }
    final destination = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(context.tr('Destination branch')),
        children: destinations
            .map(
              (b) => SimpleDialogOption(
                onPressed: () => Navigator.pop(context, b.id),
                child: Text(b.name),
              ),
            )
            .toList(),
      ),
    );
    if (destination == null || !mounted) return;
    try {
      final rows = await ref
          .read(operationsRepositoryProvider)
          .get('/ingredients', branchId: destination) as List;
      if (!mounted || ref.read(currentBranchProvider)?.id != current) return;
      final matches = rows
          .cast<Map<String, dynamic>>()
          .where(
            (i) =>
                '${i['name']}'.trim().toLowerCase() ==
                    '${source['name']}'.trim().toLowerCase() &&
                i['is_active'] == true,
          )
          .toList();
      if (matches.length != 1) {
        throw const ValidationException(
          {},
          'Destination needs exactly one matching active ingredient.',
        );
      }
      await _form(
        'Transfer ${source['name']}',
        '/stock/transfer',
        const [
          OperationField('quantity', 'Quantity in source unit', number: true),
          OperationField('reason', 'Transfer reason'),
        ],
        extra: {
          'source_ingredient_id': source['id'],
          'destination_ingredient_id': matches.single['id'],
        },
        explanation:
            'Confirm the goods are physically received. Both branch balances update together.',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e is ApiException ? e.message : '$e')),
        );
      }
    }
  }

  Widget _availability() => _catalog((product) {
        final servings = num.tryParse('${product['available_servings']}');
        return _card(
            '${product['name']}',
            [
              _metric(
                'Available base servings',
                servings == null
                    ? context.tr('Recipe not configured')
                    : '$servings',
                switch (servings) {
                  null => Icons.help_outline,
                  <= 0 => Icons.remove_circle_outline,
                  _ => Icons.check_circle_outline,
                },
                servings == null
                    ? Theme.of(context).colorScheme.primary
                    : _movementColor(servings > 0),
              ),
              const SizedBox(height: 6),
              _value(
                'Ingredient cost per serving',
                product['ingredient_cost'] == null
                    ? 'Cost incomplete'
                    : _cash(product['ingredient_cost']),
              ),
              if ((product['variants'] as List? ?? []).isNotEmpty)
                const Divider(height: 20),
              for (final v in (product['variants'] as List? ?? []))
                _value(
                  '${v['variant_name']}',
                  '${v['available_servings'] == null ? context.tr('Untracked') : context.tr('{count} servings').replaceAll('{count}', "${v['available_servings']}")} · ${v['ingredient_cost'] == null ? context.tr('Cost incomplete') : _cash(v['ingredient_cost'])}',
                ),
            ],
            icon: Icons.local_cafe_outlined);
      });

  Widget _attention(String label, Object? count) {
    final flagged = (num.tryParse('$count') ?? 0) > 0;
    return _value(label, count ?? '—',
        color: flagged ? _movementColor(false) : null);
  }

  Widget _report() {
    final report = _data as Map<String, dynamic>;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _card(
          'Sales breakdown',
          [
            _moneyPanel('Net receipts', report['net_sales'],
                Icons.receipt_long_outlined),
            const SizedBox(height: 10),
            for (final entry in const {
              'gross_sales': 'Gross receipts',
              'refunds': 'Refunds issued',
              'discounts': 'Discounts',
              'known_ingredient_cost': 'Known ingredient cost',
              'ingredient_margin': 'Ingredient margin',
              'wastage_cost': 'Known wastage cost',
              'cash_difference': 'Cash count difference',
            }.entries)
              _value(
                entry.value,
                report[entry.key] != null
                    ? _cash(report[entry.key])
                    : switch (entry.key) {
                        'known_ingredient_cost' ||
                        'ingredient_margin' ||
                        'wastage_cost' =>
                          'Incomplete costing',
                        _ => 'Unavailable',
                      },
              ),
          ],
          icon: Icons.insights_rounded),
      _card(
          'Needs attention',
          [
            _attention(
                'Items without cost snapshots', report['unknown_cost_items']),
            _attention('Unpriced wastage entries',
                report['unpriced_wastage_movements']),
            _attention('Shifts awaiting review', report['unreviewed_shifts']),
            _attention(
              'Shifts with cash differences',
              report['cash_difference_shift_count'],
            ),
            for (final raw in (report['cash_difference_shifts'] as List? ?? []))
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Shift #${raw['id']} · ${cashDifferenceDescription(raw['difference'], translate: context.tr)}',
                ),
                subtitle: Text(operationDeviceTime(raw['closed_at'])),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context
                    .push('/operations?section=Shifts&shift_id=${raw['id']}'),
              ),
            _attention(
              'Stock count adjustments with a difference',
              report['stock_count_discrepancy_count'],
            ),
            if ((report['stock_count_discrepancies'] as List? ?? []).isNotEmpty)
              Text(context.tr(
                  'Stock count history is read-only. Compare recorded and counted quantities here.')),
            for (final raw
                in (report['stock_count_discrepancies'] as List? ?? []))
              Builder(
                builder: (context) {
                  final delta = num.tryParse('${raw['quantity']}') ?? 0;
                  final counted = num.tryParse('${raw['balance_after']}') ?? 0;
                  final ingredient = InventoryIngredient(
                    id: raw['ingredient_id'] as int,
                    name: '${raw['ingredient_name']}',
                    unit: InventoryUnit(
                      id: raw['unit_id'] as int,
                      name: '${raw['unit_name']}',
                      abbreviation: '${raw['unit_abbreviation']}',
                    ),
                    currentStock: (num.tryParse('${raw['current_stock']}') ?? 0)
                        .toDouble(),
                    reorderThreshold:
                        (num.tryParse('${raw['reorder_threshold']}') ?? 0)
                            .toDouble(),
                    isLowStock: false,
                    isActive: raw['is_active'] == true || raw['is_active'] == 1,
                  );
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '${raw['ingredient_name']} · ${delta > 0 ? '+' : ''}$delta ${ingredient.unit.abbreviation}',
                    ),
                    subtitle: Text(
                      'Recorded ${(counted - delta).toStringAsFixed(3)} → '
                      'counted ${counted.toStringAsFixed(3)} ${ingredient.unit.abbreviation}\n'
                      '${raw['reason']} · ${operationDeviceTime(raw['created_at'])} (device time)',
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(
                      '/inventory/history?movement_id=${raw['id']}',
                      extra: ingredient,
                    ),
                  );
                },
              ),
            _attention(
              'Cash payments outside a shift',
              report['unassigned_cash_payments'],
            ),
          ],
          icon: Icons.fact_check_outlined),
      Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
              context.tr(
                  'Ingredient margin uses receipt and consumption dates. It excludes wastage, rent, salaries and other operating costs. Refunds appear on the date issued.'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  height: 1.6,
                  color: Theme.of(context).colorScheme.onSurfaceVariant))),
      const SizedBox(height: 16),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    ref.listen(currentBranchProvider, (old, next) {
      if (old?.id != next?.id) {
        _shiftFilterId = null;
        _query = '';
        _load();
      }
    });
    if (auth is! AuthAuthenticated) {
      return Scaffold(
        body: PageContent(
          maxWidth: 1000,
          child: Center(child: Text(context.tr('Sign in to continue.'))),
        ),
      );
    }
    if (ref.watch(currentBranchProvider) == null) {
      return Scaffold(
        appBar: PageAppBar(title: Text(context.tr('Daily Operations'))),
        body: PageContent(
          maxWidth: 1000,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                context.tr('Select a branch to view Daily Operations.'),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
    }
    final sections = [
      'Shifts',
      if (auth.user.hasPermission('inventory.view')) ...[
        'Stock counts',
        'Availability',
      ],
      if (auth.user.hasPermission('reports.view')) 'Owner report',
    ];
    return Scaffold(
      appBar: PageAppBar(
        title: Text(context.tr('Daily Operations')),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
            tooltip: context.tr('Refresh'),
          ),
          IconButton(
            onPressed: () => context.go('/pos'),
            icon: const Icon(Icons.point_of_sale),
            tooltip: context.tr('New takeaway order'),
          ),
        ],
      ),
      body: PageContent(
        maxWidth: 1000,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(children: [
              Icon(Icons.storefront_outlined,
                  size: 18, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(
                ref.watch(currentBranchProvider)?.name ?? context.tr('Select a branch'),
                style: Theme.of(context).textTheme.titleMedium,
              ))
            ]),
            const SizedBox(height: 12),
            LayoutBuilder(builder: (context, box) {
              final colors = Theme.of(context).colorScheme;
              final minWidth = MediaQuery.textScalerOf(context).scale(80);
              final columns = box.maxWidth >= sections.length * minWidth
                  ? sections.length
                  : box.maxWidth >= minWidth * 2
                      ? 2
                      : 1;
              return Material(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(18),
                  clipBehavior: Clip.antiAlias,
                  child: Wrap(runSpacing: 4, children: [
                    for (final s in sections)
                      SizedBox(
                          width: box.maxWidth / columns,
                          child: Semantics(
                              selected: _section == s,
                              child: TextButton(
                                style: TextButton.styleFrom(
                                  padding:
                                      const EdgeInsets.fromLTRB(2, 12, 2, 0),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                  foregroundColor: _section == s
                                      ? colors.primary
                                      : colors.onSurfaceVariant,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _section = s;
                                    _query = '';
                                  });
                                  _load();
                                },
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                          switch (s) {
                                            'Shifts' => Icons.schedule,
                                            'Stock counts' =>
                                              Icons.inventory_2_outlined,
                                            'Availability' =>
                                              Icons.local_cafe_outlined,
                                            _ => Icons.insights,
                                          },
                                          color: _section == s
                                              ? colors.primary
                                              : colors.onSurfaceVariant,
                                          size: 22),
                                      const SizedBox(height: 6),
                                      Text(
                                          context.tr(s == 'Owner report' &&
                                                  Localizations.localeOf(
                                                              context)
                                                          .languageCode ==
                                                      'km'
                                              ? 'Reports'
                                              : s),
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: _section == s
                                                  ? FontWeight.w700
                                                  : FontWeight.w500)),
                                      const SizedBox(height: 9),
                                      AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 160),
                                        width: _section == s ? 32 : 0,
                                        height: 3,
                                        decoration: BoxDecoration(
                                            color: colors.primary,
                                            borderRadius:
                                                BorderRadius.circular(3)),
                                      ),
                                    ]),
                              ))),
                  ]));
            }),
            const SizedBox(height: 16),
            if (_section == 'Owner report') ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final days in [1, 7, 30])
                    ChoiceChip(
                      label:
                          Text(context.tr(days == 1 ? 'Today' : '$days days')),
                      selected: _days == days,
                      onSelected: (_) {
                        setState(() => _days = days);
                        _load();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (auth.user.branches.length > 1)
                SwitchListTile(
                  title: Text(context.tr('Compare accessible branches')),
                  value: _compare,
                  onChanged: (v) {
                    setState(() => _compare = v);
                    _load();
                  },
                ),
            ],
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_error != null)
              _card('Could not load operations', [
                Text(context.tr(_error!)),
                TextButton(onPressed: _load, child: Text(context.tr('Retry'))),
              ])
            else if (_data != null)
              switch (_section) {
                'Stock counts' => _stock(auth),
                'Availability' => _availability(),
                'Owner report' => _report(),
                _ => _shifts(auth),
              },
            if (!_loading && _section == 'Owner report')
              for (final branch in _comparisons)
                _card('${branch['branch']}', [
                  _value('Gross receipts', _cash(branch['gross_sales'])),
                  _value('Net receipts', _cash(branch['net_sales'])),
                  _value('Cash difference', _cash(branch['cash_difference'])),
                  _value('Cost incomplete items', branch['unknown_cost_items']),
                ]),
            for (final operation in _pending) _savedOperation(operation),
          ],
        ),
      ),
    );
  }
}
