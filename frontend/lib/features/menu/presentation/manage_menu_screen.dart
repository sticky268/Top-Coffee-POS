import 'package:top_coffee_pos/core/l10n/messages.dart';
import '../../../core/widgets/studio_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/branch/current_branch_provider.dart';
import '../../../core/widgets/page_app_bar.dart';
import '../../../core/widgets/page_content.dart';
import '../../../core/subscription/subscription_action_guard.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/application/auth_state.dart';
import '../../products/domain/managed_product_models.dart';
import '../../pos/domain/pos_models.dart';
import '../../products/presentation/product_form_screen.dart';
import 'branch_availability_dialog.dart';
import '../data/menu_repository.dart';
import '../../pos/application/pos_catalog_controller.dart';
import 'menu_editor_screen.dart';

class ManageMenuScreen extends ConsumerWidget {
  const ManageMenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final allowed =
        auth is AuthAuthenticated && auth.user.hasPermission('products.manage');
    final branch = ref.watch(currentBranchProvider);
    if (allowed) {
      const sections = [
        (
          'Items',
          'Add and manage individual menu items.',
          Icons.local_cafe_outlined
        ),
        ('Combos', 'Create and manage combo meals.', Icons.fastfood_outlined),
        (
          'Categories',
          'Organize menu items by category.',
          Icons.category_outlined
        ),
        (
          'Discounts',
          'Set up promotions and discounts.',
          Icons.discount_outlined
        ),
        ('Modifiers', 'Manage milk, size, sugar and extras.', Icons.tune),
      ];
      return Scaffold(
        appBar: PageAppBar(title: Text(context.tr('Manage Menu'))),
        body: PageContent(
            maxWidth: 1200,
            child: ListView(
              padding: const EdgeInsets.all(28),
              children: [
                Text(context.tr('Manage Menu'),
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(branch?.name ??
                    context.tr('Select a branch on the dashboard')),
                const SizedBox(height: 24),
                StudioActionBoard(actions: [
                  for (final section in sections.take(2))
                    StudioAction(
                        section.$1,
                        section.$2,
                        section.$3,
                        branch == null
                            ? null
                            : () async {
                                await Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                        builder: (_) => MenuSectionScreen(
                                            section: section.$1)));
                                ref.invalidate(menuDataProvider);
                              }),
                ]),
                const SizedBox(height: 16),
                StudioActionBoard(actions: [
                  for (final section in sections.skip(2))
                    StudioAction(
                        section.$1,
                        section.$2,
                        section.$3,
                        branch == null
                            ? null
                            : () async {
                                await Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                        builder: (_) => MenuSectionScreen(
                                            section: section.$1)));
                                ref.invalidate(menuDataProvider);
                              }),
                ]),
              ],
            )),
      );
    }
    return Scaffold(
      appBar: PageAppBar(title: Text(context.tr('Manage Menu'))),
      body: PageContent(
        maxWidth: 1000,
        child: Center(
          child: Text(
            context.tr('You do not have permission to manage the menu.'),
          ),
        ),
      ),
    );
  }
}

class MenuSectionScreen extends ConsumerStatefulWidget {
  const MenuSectionScreen({super.key, required this.section});
  final String section;
  @override
  ConsumerState<MenuSectionScreen> createState() => _MenuSectionState();
}

class _MenuSectionState extends ConsumerState<MenuSectionScreen> {
  final searchController = TextEditingController();
  String search = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  bool archived = false;

  Future<void> edit(MenuRecord data, MenuRecord? record) async {
    if (widget.section == 'Categories' &&
        record != null &&
        record['branch_id'] == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
                'This shared category is managed centrally. Create a branch category to customise your menu.'),
          ),
        ),
      );
      return;
    }
    if (widget.section == 'Items') {
      final categories = (data['categories'] as List)
          .map((e) => PosCategory.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      if (categories.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('Create a category first.'))),
        );
        return;
      }
      await context.push(
        '/products/form',
        extra: ProductFormArgs(
          categories: categories,
          initialProduct:
              record == null ? null : ManagedProduct.fromJson(record),
        ),
      );
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => MenuEditorScreen(
            section: widget.section,
            catalog: data,
            initial: record,
          ),
        ),
      );
    }
    ref.invalidate(menuDataProvider);
    ref.invalidate(posCatalogControllerProvider);
  }

  @override
  Widget build(BuildContext context) {
    final asyncData = ref.watch(menuDataProvider);
    final sectionLabel = context.tr(widget.section).toLowerCase();
    final canModify = SubscriptionActionGuard.canModify(ref);
    return Scaffold(
      appBar: PageAppBar(title: Text(context.tr(widget.section))),
      floatingActionButton: asyncData.hasValue && canModify
          ? FloatingActionButton.extended(
              onPressed: () => edit(asyncData.requireValue, null),
              icon: const Icon(Icons.add),
              label: Text(
                context.tr(switch (widget.section) {
                  'Categories' => 'Add category',
                  'Items' => 'Add item',
                  'Combos' => 'Add combo',
                  'Discounts' => 'Add discount',
                  _ => 'Add modifier group',
                }),
              ),
            )
          : null,
      body: PageContent(
        maxWidth: 1000,
        child: asyncData.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(context.tr('Could not load the menu.')),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(context.tr(menuError(error))),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(menuDataProvider),
                  child: Text(context.tr('Retry')),
                ),
              ],
            ),
          ),
          data: (data) {
            final source = data[
                widget.section == 'Items' || widget.section == 'Combos'
                    ? 'products'
                    : widget.section.toLowerCase()] as List;
            final rows = source
                .map((e) => Map<String, dynamic>.from(e as Map))
                .where((row) {
              final combo = (row['combo_slots'] as List? ?? []).isNotEmpty;
              return (widget.section != 'Items' || !combo) &&
                  (widget.section != 'Combos' || combo) &&
                  (archived || row['is_active'] != false) &&
                  '${row['name']}'.toLowerCase().contains(
                        search.trim().toLowerCase(),
                      );
            }).toList();
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    controller: searchController,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      labelText: context
                          .tr('Search {section}')
                          .replaceAll('{section}', sectionLabel),
                      suffixIcon: search.isEmpty
                          ? null
                          : IconButton(
                              tooltip: context.tr('Clear search'),
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                searchController.clear();
                                setState(() => search = '');
                              },
                            ),
                    ),
                    onChanged: (v) => setState(() => search = v),
                  ),
                ),
                SwitchListTile(
                  title: Text(context.tr('Include archived')),
                  subtitle: Text(
                    context
                        .tr(rows.length == 1
                            ? '{count} entry shown'
                            : '{count} entries shown')
                        .replaceAll('{count}', '${rows.length}'),
                  ),
                  value: archived,
                  onChanged: (v) => setState(() => archived = v),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(menuDataProvider);
                      await ref.read(menuDataProvider.future);
                    },
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: rows.isEmpty ? 1 : rows.length,
                      itemBuilder: (_, index) {
                        if (rows.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              children: [
                                Icon(
                                  search.trim().isEmpty
                                      ? Icons.menu_book_outlined
                                      : Icons.search_off,
                                  size: 40,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  search.trim().isEmpty
                                      ? context
                                          .tr('No {section} to show.')
                                          .replaceAll('{section}', sectionLabel)
                                      : 'No matches for “${search.trim()}”.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  search.trim().isNotEmpty
                                      ? context.tr(
                                          'Try another name or clear the search.')
                                      : canModify
                                          ? context.tr(
                                              'Use the Add button to create your first entry, or include archived entries.')
                                          : context.tr(
                                              'Include archived entries or contact your manager.'),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          );
                        }
                        final row = rows[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            title: Text('${row['name']}'),
                            subtitle: Text(
                              row['is_active'] == false
                                  ? context.tr('Archived · history retained')
                                  : widget.section == 'Discounts'
                                      ? '${row['type'] == 'percent' ? '${row['value']}%' : '\$${row['value']}'} · ${row['branch_id'] == null ? 'All branches' : 'This branch'}'
                                      : widget.section == 'Items' ||
                                              widget.section == 'Combos'
                                          ? 'Base price \$${row['base_price']} · tap to edit'
                                          : widget.section == 'Categories'
                                              ? 'Display order ${row['sort_order']} · ${row['branch_id'] == null ? 'Shared category' : 'This branch'}'
                                              : '${(row['modifiers'] as List? ?? []).length} options · shared across the business',
                            ),
                            trailing: widget.section == 'Items' ||
                                    widget.section == 'Combos'
                                ? PopupMenuButton<String>(
                                    enabled: canModify,
                                    tooltip: context.tr('Item actions'),
                                    onSelected: (action) async {
                                      if (action == 'edit') {
                                        await edit(data, row);
                                      }
                                      if (action == 'branch' &&
                                          context.mounted) {
                                        await showDialog<bool>(
                                          context: context,
                                          builder: (_) =>
                                              BranchAvailabilityDialog(
                                            product: row,
                                          ),
                                        );
                                        ref.invalidate(menuDataProvider);
                                        ref.invalidate(
                                          posCatalogControllerProvider,
                                        );
                                      }
                                    },
                                    itemBuilder: (_) => [
                                      PopupMenuItem(
                                        value: 'edit',
                                        child: Text(
                                            context.tr('Edit shared item')),
                                      ),
                                      PopupMenuItem(
                                        value: 'branch',
                                        child: Text(
                                          context.tr(
                                              'Branch pricing & availability'),
                                        ),
                                      ),
                                    ],
                                  )
                                : const Icon(Icons.chevron_right),
                            onTap: canModify ? () => edit(data, row) : null,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
