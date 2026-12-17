import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../features/pos/data/pos_repository.dart';
import '../../features/pos/domain/pos_models.dart';
import '../../features/pos/presentation/widgets/inline_discount_controls.dart';
import 'order_outbox.dart';
import 'order_sync.dart';

final holdProductsProvider = FutureProvider.autoDispose
    .family<Map<int, PosProduct>, OrderScope>((ref, scope) async {
  final products = await ref
      .watch(posRepositoryProvider)
      .getProducts(branchId: scope.branchId);
  return {for (final product in products) product.id: product};
});

final holdTablesProvider = FutureProvider.autoDispose
    .family<Map<int, String>, OrderScope>((ref, scope) async {
  final tables = await ref
      .watch(posRepositoryProvider)
      .getTables(branchId: scope.branchId);
  return {for (final table in tables) table.id: table.name};
});

/// Resolve display names only. The original request remains the source for replay.
class HoldSummary extends ConsumerWidget {
  const HoldSummary({super.key, required this.order});
  final PendingOrder order;

  String _line(Map item, Map<int, PosProduct> products) {
    final product = products[item['product_id']];
    final variant = item['product_variant_id'];
    final options = <Object?, String>{};
    for (final group
        in product?.modifierGroups ?? const <Map<String, dynamic>>[]) {
      final values = group['options'];
      if (values is List) {
        for (final option in values.whereType<Map>()) {
          if (option['name'] is String) {
            options[option['id']] = option['name'] as String;
          }
        }
      }
    }
    final modifiers = item['modifier_ids'];
    final choices = item['combo_selections'];
    return [
      "${item['quantity']} × ${product?.name ?? 'Product #${item['product_id']}'}",
      if (variant != null)
        product?.variants.where((v) => v.id == variant).firstOrNull?.name ??
            'Variant #$variant',
      if (modifiers is List)
        for (final id in modifiers) options[id] ?? 'Modifier #$id',
      if (choices is List)
        for (final id in choices) products[id]?.name ?? 'Choice #$id',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = (userId: order.userId, branchId: order.branchId);
    final active = ref.watch(orderScopeProvider) == scope;
    final data = order.payload;
    final items = data['items'];
    final table = data['table_id'];
    final offer = data['menu_discount_id'];
    final products =
        active ? ref.watch(holdProductsProvider(scope)).asData?.value : null;
    final name = active
        ? ref.watch(holdTablesProvider(scope)).asData?.value[table]
        : null;
    final selectedOffer = active && offer != null
        ? ref
            .watch(discountOffersProvider(scope.branchId))
            .asData
            ?.value
            .where((o) => o['id'] == offer)
            .firstOrNull
        : null;
    final offerName = selectedOffer?['name'];
    final amount = num.tryParse('${data['discount_total']}');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 8),
      Text("Hold request · ${name ?? 'Table ID ${table ?? 'unknown'}'}",
          style: Theme.of(context).textTheme.titleSmall),
      if (items is List)
        for (final item in items.whereType<Map>())
          Text(_line(item, products ?? const {})),
      if (offer != null || (amount != null && amount > 0))
        Text([
          offerName ?? (offer == null ? 'Custom discount' : 'Offer #$offer'),
          if (amount != null && amount.isFinite)
            NumberFormat.currency(symbol: r'$', decimalDigits: 2)
                .format(amount),
        ].join(' · ')),
      const SizedBox(height: 8),
    ]);
  }
}
