import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:flutter/material.dart';

import 'inline_discount_controls.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/widgets/app_buttons.dart' as pos_ui;
import '../../../../core/theme/app_surfaces.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../application/cart_controller.dart';
import '../../domain/pos_models.dart';
import 'cart_line_tile.dart';
import 'checkout_summary.dart';

class CartPanel extends ConsumerStatefulWidget {
  const CartPanel({super.key, this.selectedTable});

  final PosTable? selectedTable;

  @override
  ConsumerState<CartPanel> createState() => _CartPanelState();
}

class _CartPanelState extends ConsumerState<CartPanel> {
  // The keyboard can move the editor between the pinned and scrollable layouts.
  final _discountKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final selectedTable = widget.selectedTable;
    final cart = ref.watch(cartControllerProvider);
    final cartNotifier = ref.read(cartControllerProvider.notifier);
    final theme = Theme.of(context);
    final currency = NumberFormat.currency(symbol: '\$');

    return Material(
      color: AppSurfaces.background(theme.colorScheme),
      shape: AppSurfaces.shape(theme.colorScheme, radius: AppRadius.panel),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Keep the whole panel scrollable when the summary and saved-discount
          // controls would leave too little room to edit a cart line.
          final compact = constraints.maxHeight < 600 ||
              MediaQuery.textScalerOf(context).scale(14) > 20;
          final lines = cart.isEmpty
              ? const _EmptyCart()
              : ListView.separated(
                  shrinkWrap: compact,
                  physics:
                      compact ? const NeverScrollableScrollPhysics() : null,
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  itemCount: cart.items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 2),
                  itemBuilder: (context, index) =>
                      CartLineTile(item: cart.items[index]),
                );
          final discounts = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SummaryLine(
                    label: context.tr('Subtotal'),
                    value: currency.format(cart.subtotal)),
                InlineDiscountControls(
                  key: _discountKey,
                  subtotal: cart.subtotal,
                  discountTotal: cart.discountTotal,
                  selectedOffer: cart.menuDiscount,
                  onChanged: (amount, offer) {
                    if (offer == null) {
                      cartNotifier.setDiscount(amount);
                    } else {
                      cartNotifier.selectMenuDiscount(offer);
                    }
                  },
                ),
              ]);
          final children = <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xs),
              child: Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius:
                              BorderRadius.circular(AppRadius.control),
                        ),
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(
                            Icons.receipt_long_rounded,
                            color: theme.colorScheme.onPrimaryContainer,
                            size: 22,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr('Current Order'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${context.itemCountLabel(cart.totalItemCount)}'
                              '${selectedTable == null ? '' : ' · ${selectedTable.name}'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (!cart.isEmpty)
                    pos_ui.DangerButton.outlinedIcon(
                      onPressed: () => _confirmClearCart(context, cartNotifier),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: Text(context.tr('Clear Cart')),
                    ),
                ],
              ),
            ),
            if (compact) lines else Expanded(child: lines),
            const Divider(height: 1),
            Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                10,
                16,
                10 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (compact)
                    discounts
                  else
                    Flexible(child: SingleChildScrollView(child: discounts)),
                  CheckoutTotalCard(value: currency.format(cart.total)),
                  const SizedBox(height: AppSpacing.sm),
                  pos_ui.PosActionButton(
                    onPressed: cart.isEmpty
                        ? null
                        : () => context.push(
                              '/pos/checkout',
                              extra: selectedTable,
                            ),
                    style: const ButtonStyle(
                      minimumSize: WidgetStatePropertyAll(Size(48, 48)),
                      padding: WidgetStatePropertyAll(
                        EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      ),
                    ),
                    child: Text(context.tr('Review & checkout')),
                  ),
                ],
              ),
            ),
          ];
          if (compact) {
            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: children[0]),
                SliverToBoxAdapter(child: lines),
                SliverLayoutBuilder(
                  builder: (context, sliver) => SliverToBoxAdapter(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: (sliver.viewportMainAxisExtent -
                                sliver.precedingScrollExtent)
                            .clamp(0.0, double.infinity),
                      ),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: children.skip(2).toList(),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...children.take(3),
              ConstrainedBox(
                  constraints:
                      BoxConstraints(maxHeight: constraints.maxHeight - 176),
                  child: children.last)
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmClearCart(
    BuildContext context,
    CartController notifier,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('Clear cart?')),
        content:
            Text(context.tr('This removes every item currently in the cart.')),
        actions: [
          pos_ui.SecondaryButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.tr('Cancel')),
          ),
          pos_ui.DangerButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.tr('Clear')),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      notifier.clear();
    }
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return CheckoutAmountRow(label: label, value: value);
  }
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.shopping_cart_outlined,
              size: 36,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              context.tr('Your cart is empty'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              context.tr('Tap a product to start this order.'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
