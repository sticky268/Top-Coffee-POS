import 'package:flutter/material.dart';
import '../../../core/widgets/page_app_bar.dart';
import '../../../core/theme/coffee_studio_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/branch/current_branch_provider.dart';
import '../../../core/receipt/last_receipt_provider.dart';
import '../../../core/printer/cash_drawer_providers.dart';
import '../../../core/widgets/app_buttons.dart' as pos_ui;
import '../../../core/widgets/receipt_action_buttons.dart';
import '../application/pos_catalog_controller.dart';
import '../application/cart_controller.dart';
import 'widgets/variant_selector_sheet.dart';
import 'widgets/menu_selection_sheet.dart';
import 'cash_drawer_button.dart';
import '../application/pos_catalog_state.dart';
import '../domain/pos_models.dart';
import 'widgets/cart_panel.dart';
import 'widgets/phone_cart_bar.dart';
import 'widgets/category_selector.dart';
import 'widgets/category_rail.dart';
import 'widgets/product_grid.dart';
import 'widgets/product_search_field.dart';

/// The cashier's New Order screen ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â category tabs, product grid, and cart,
/// in a layout that adapts between a phone (stacked vertically) and a
/// tablet/desktop (two-panel) arrangement.
class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key, this.initialTable});

  final PosTable? initialTable;

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  PosTable? _selectedTable;
  int? _selectedBranchId;

  @override
  void initState() {
    super.initState();
    _selectedBranchId = ref.read(currentBranchProvider)?.id;
    _selectedTable =
        widget.initialTable ?? ref.read(cartControllerProvider).table;
    if (_selectedTable?.branchId != null &&
        _selectedTable!.branchId != _selectedBranchId) {
      _selectedTable = null;
    }
    final initialTable = _selectedTable;
    if (initialTable != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            ref.read(currentBranchProvider)?.id == _selectedBranchId) {
          ref.read(cartControllerProvider.notifier).selectTable(initialTable);
        }
      });
    }
  }

  Future<void> _openTableSelector() async {
    final table = await context.push<PosTable>('/pos/select-table?select=true');

    if (table != null && mounted) {
      ref.read(cartControllerProvider.notifier).selectTable(table);
      setState(() {
        _selectedTable = table;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final drawerScope = ref.watch(cashDrawerScopeProvider);
    final compactToolbar = MediaQuery.sizeOf(context).width < 760;
    final catalogState = ref.watch(posCatalogControllerProvider);
    final lastReceipt = ref.watch(lastCompletedOrderProvider).asData?.value;
    final draft = ref.watch(cartControllerProvider);
    _selectedTable = draft.table;
    ref.listen(currentBranchProvider, (previous, next) {
      if (previous?.id == next?.id) return;
      _selectedBranchId = next?.id;
      if (_selectedTable != null && mounted) {
        setState(() {
          _selectedTable = null;
        });
      }
    });

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        context.go('/home');
      },
      child: Scaffold(
        appBar: PageAppBar(
          toolbarHeight: compactToolbar
              ? (MediaQuery.textScalerOf(context).scale(16) * 1.5 +
                      MediaQuery.textScalerOf(context).scale(11) * 1.3 +
                      8)
                  .clamp(56, 160)
                  .toDouble()
              : null,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                draft.isEmpty ? 'New Order' : 'Current Order',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: compactToolbar
                    ? Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: CoffeeStudioTheme.active(context)
                            ? Colors.white
                            : null)
                    : null,
              ),
              if (compactToolbar)
                Text(
                  _selectedTable == null
                      ? 'Takeaway'
                      : 'Dine-in · ${_selectedTable!.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: CoffeeStudioTheme.active(context)
                          ? Colors.white70
                          : null),
                ),
            ],
          ),
          titleSpacing: compactToolbar ? 0 : null,
          leading: pos_ui.IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: 'Back to Dashboard',
            onPressed: () => context.go('/home'),
          ),
          bottom: compactToolbar
              ? null
              : PreferredSize(
                  preferredSize: Size.fromHeight(
                    (MediaQuery.textScalerOf(context).scale(14) * 1.5 + 16)
                        .clamp(56, 110),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Row(
                      children: [
                        Icon(
                          _selectedTable == null
                              ? Icons.shopping_bag_outlined
                              : Icons.table_restaurant_outlined,
                          size: 20,
                          color: CoffeeStudioTheme.active(context)
                              ? Colors.white
                              : Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Tooltip(
                            message: _selectedTable == null
                                ? 'Takeaway'
                                : 'Dine-in · ${_selectedTable!.name}',
                            child: Text(
                              _selectedTable == null
                                  ? 'Takeaway'
                                  : 'Dine-in · ${_selectedTable!.name}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: CoffeeStudioTheme.active(context)
                                          ? Colors.white
                                          : null),
                            ),
                          ),
                        ),
                        CashDrawerButton(compact: compactToolbar),
                      ],
                    ),
                  ),
                ),
          actions: [
            if (compactToolbar) const CashDrawerButton(compact: true),
            if (drawerScope != null)
              pos_ui.IconButton(
                boxed: true,
                tooltip: 'Drawer activity',
                icon: const Icon(Icons.history),
                onPressed: () => context.push('/drawer-activity'),
              ),
            if (compactToolbar)
              pos_ui.IconButton(
                boxed: true,
                tooltip: 'Last Receipt',
                onPressed: lastReceipt == null
                    ? null
                    : () => showLastReceiptDialog(
                          context: context,
                          orderId: lastReceipt.id,
                          orderReference: lastReceipt.displayOrderReference,
                        ),
                icon: const Icon(Icons.receipt_long_outlined),
              )
            else
              pos_ui.OutlinedButton.icon(
                onPressed: lastReceipt == null
                    ? null
                    : () => showLastReceiptDialog(
                          context: context,
                          orderId: lastReceipt.id,
                          orderReference: lastReceipt.displayOrderReference,
                        ),
                icon: const Icon(Icons.receipt_long_outlined),
                label: const Text('Last Receipt'),
              ),
            SizedBox(width: compactToolbar ? 0 : 8),
            if (compactToolbar)
              pos_ui.IconButton(
                boxed: true,
                tooltip: 'Dine-in',
                onPressed: _openTableSelector,
                icon: const Icon(Icons.table_restaurant),
              )
            else
              pos_ui.OutlinedButton.icon(
                onPressed: _openTableSelector,
                icon: const Icon(Icons.table_restaurant),
                label: const Text('Dine-in'),
              ),
            SizedBox(width: compactToolbar ? 0 : 8),
          ],
        ),
        body: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 760;
              final productColumns = constraints.maxWidth >= 1024
                  ? 4
                  : (constraints.maxWidth >= 600 ? 3 : 2);

              return switch (catalogState) {
                PosCatalogLoading() => const _CatalogLoading(),
                PosCatalogError(:final message) => _CatalogErrorView(
                    message: message,
                    onRetry: () => ref
                        .read(posCatalogControllerProvider.notifier)
                        .refresh(),
                  ),
                PosCatalogLoaded(
                  :final categories,
                  :final selectedCategoryId,
                  :final visibleProducts,
                ) =>
                  isCompact
                      ? _PhoneLayout(
                          categories: categories,
                          selectedCategoryId: selectedCategoryId,
                          products: visibleProducts,
                          crossAxisCount: productColumns,
                          selectedTable: _selectedTable,
                        )
                      : _TabletLayout(
                          categories: categories,
                          selectedCategoryId: selectedCategoryId,
                          products: visibleProducts,
                          crossAxisCount: productColumns,
                          selectedTable: _selectedTable,
                        ),
              };
            },
          ),
        ),
      ),
    );
  }
}

class _PhoneLayout extends ConsumerWidget {
  const _PhoneLayout({
    required this.categories,
    required this.selectedCategoryId,
    required this.products,
    required this.crossAxisCount,
    required this.selectedTable,
  });

  final List<PosCategory> categories;
  final int? selectedCategoryId;
  final List<PosProduct> products;
  final int crossAxisCount;
  final PosTable? selectedTable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    PosCategory? selectedCategory;
    for (final category in categories) {
      if (category.id == selectedCategoryId) {
        selectedCategory = category;
        break;
      }
    }

    return LayoutBuilder(
      builder: (context, viewport) => DecoratedBox(
        decoration: BoxDecoration(color: theme.scaffoldBackgroundColor),
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                key: const PageStorageKey('phone-pos-catalog'),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(0, 12, 0, 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primaryContainer,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    Icons.local_cafe_rounded,
                                    color: theme.colorScheme.onPrimaryContainer,
                                    size: 21,
                                  ),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'OUR MENU',
                                        style: theme.textTheme.labelSmall?.copyWith(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.15,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Choose your favourites',
                                        style: theme.textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.surface,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: theme.colorScheme.outlineVariant,
                                    ),
                                  ),
                                  child: Text(
                                    '${products.length} items',
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          ProductSearchField(
                            onSubmitted: (code) => _scanProduct(context, ref, code),
                            onChanged: (query) => ref
                                .read(posCatalogControllerProvider.notifier)
                                .updateSearchQuery(query),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                            child: Text(
                              'BROWSE CATEGORIES',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          CategorySelector(
                            categories: categories,
                            selectedCategoryId: selectedCategoryId,
                            onSelected: (id) => ref
                                .read(posCatalogControllerProvider.notifier)
                                .selectCategory(id),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              selectedCategory?.name ?? 'All products',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            '${products.length} available',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ProductGrid(
                    products: products,
                    crossAxisCount: crossAxisCount,
                    sliver: true,
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            PhoneCartBar(
              selectedTable: selectedTable,
              compact: viewport.maxHeight < 420 ||
                  MediaQuery.viewInsetsOf(context).bottom > 0,
            ),
          ],
        ),
      ),
    );
  }
}

class _TabletLayout extends ConsumerWidget {
  const _TabletLayout({
    required this.categories,
    required this.selectedCategoryId,
    required this.products,
    required this.crossAxisCount,
    required this.selectedTable,
  });

  final List<PosCategory> categories;
  final int? selectedCategoryId;
  final List<PosProduct> products;
  final int crossAxisCount;
  final PosTable? selectedTable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 156,
          child: CategoryRail(
            categories: categories,
            selectedCategoryId: selectedCategoryId,
            onSelected: (id) => ref
                .read(posCatalogControllerProvider.notifier)
                .selectCategory(id),
          ),
        ),
        const VerticalDivider(width: 1),
        Expanded(
          child: Column(
            children: [
              const SizedBox(height: 16),
              ProductSearchField(
                onSubmitted: (code) => _scanProduct(context, ref, code),
                onChanged: (query) => ref
                    .read(posCatalogControllerProvider.notifier)
                    .updateSearchQuery(query),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ProductGrid(
                  products: products,
                  crossAxisCount: crossAxisCount,
                ),
              ),
            ],
          ),
        ),
        const VerticalDivider(width: 1),
        SizedBox(
          width: MediaQuery.sizeOf(context).width >= 1200 ? 370 : 330,
          child: CartPanel(selectedTable: selectedTable),
        ),
      ],
    );
  }
}

class _CatalogLoading extends StatelessWidget {
  const _CatalogLoading();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}

class _CatalogErrorView extends StatelessWidget {
  const _CatalogErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 40, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text('Could not load the menu', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            pos_ui.PrimaryButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

void _scanProduct(BuildContext context, WidgetRef ref, String code) async {
  final catalog = ref.read(posCatalogControllerProvider);
  if (catalog is! PosCatalogLoaded) return;
  final matches = catalog.products
      .where(
        (product) =>
            product.sku?.trim().toLowerCase() == code.trim().toLowerCase(),
      )
      .toList();
  if (matches.length != 1) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('SKU not found. Search by product name.')),
    );
    return;
  }
  final product = matches.single;
  if (product.needsConfiguration) {
    final item = await showMenuSelection(
      context,
      product,
      catalog: catalog.products,
    );
    if (item == null || !context.mounted) return;
    ref.read(cartControllerProvider.notifier).addItem(
          product,
          variant: item.variant,
          modifierIds: item.modifierIds,
          comboSelections: item.comboSelections,
          extraCents: item.extraCents,
          configurationLabel: item.configurationLabel,
        );
  } else if (product.hasVariants) {
    showVariantSelector(context, ref, product);
  } else {
    ref.read(cartControllerProvider.notifier).addItem(product);
  }
}
