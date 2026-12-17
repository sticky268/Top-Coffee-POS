import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:top_coffee_pos/core/widgets/page_app_bar.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/page_content.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/branch/current_branch_provider.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../core/subscription/subscription_action_guard.dart';
import '../../../core/widgets/app_buttons.dart' as pos_ui;
import '../../pos/domain/pos_models.dart';
import '../application/products_controller.dart';
import '../application/products_state.dart';
import '../data/products_repository.dart';

class CategoryManagementScreen extends ConsumerStatefulWidget {
  const CategoryManagementScreen({super.key});

  @override
  ConsumerState<CategoryManagementScreen> createState() =>
      _CategoryManagementScreenState();
}

class _CategoryManagementScreenState
    extends ConsumerState<CategoryManagementScreen> {
  final _nameController = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _createCategory() async {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.tr('Enter a category name'))));
      return;
    }

    final branch = ref.read(currentBranchProvider);

    if (branch == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.tr('No branch is selected'))));
      return;
    }

    setState(() => _isSaving = true);

    try {
      await ref
          .read(productsRepositoryProvider)
          .createCategory(branchId: branch.id, name: name);

      if (!mounted) return;

      _nameController.clear();

      await ref.read(productsControllerProvider.notifier).refresh();

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('"$name" created')));
    } catch (e) {
      if (!mounted) return;

      final message =
          e is ApiException ? e.message : 'Could not create category';

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.tr(message))));
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _editCategory(PosCategory category) async {
    final nameController = TextEditingController(text: category.name);
    final sortOrderController = TextEditingController(
      text: category.sortOrder.toString(),
    );

    try {
      final result = await showDialog<_CategoryEditResult>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(context.tr('Edit Category')),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: context.tr('Category name'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: sortOrderController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: context.tr('Sort order'),
                    helperText: context.tr('Lower numbers appear first'),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              pos_ui.SecondaryButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(context.tr('Cancel')),
              ),
              pos_ui.PrimaryButton(
                onPressed: () {
                  final name = nameController.text.trim();
                  final sortOrder = int.tryParse(
                    sortOrderController.text.trim(),
                  );

                  if (name.isEmpty || sortOrder == null || sortOrder < 0) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(
                        content: Text(
                          context.tr('Enter a valid name and sort order (0 or higher)'),
                        ),
                      ),
                    );
                    return;
                  }

                  Navigator.of(
                    dialogContext,
                  ).pop(_CategoryEditResult(name: name, sortOrder: sortOrder));
                },
                child: Text(context.tr('Save')),
              ),
            ],
          );
        },
      );

      if (result == null || !mounted) return;

      setState(() => _isSaving = true);

      try {
        await ref.read(productsRepositoryProvider).updateCategory(
              categoryId: category.id,
              name: result.name,
              sortOrder: result.sortOrder,
            );

        if (!mounted) return;

        await ref.read(productsControllerProvider.notifier).refresh();

        if (!mounted) return;

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('"${result.name}" updated')));
      } catch (e) {
        if (!mounted) return;

        final message =
            e is ApiException ? e.message : 'Could not update category';

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr(message))));
      } finally {
        if (mounted) {
          setState(() => _isSaving = false);
        }
      }
    } finally {
      nameController.dispose();
      sortOrderController.dispose();
    }
  }

  Future<void> _deactivateCategory(PosCategory category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(context.tr('Deactivate Category?')),
          content: Text(
            'Are you sure you want to deactivate "${category.name}"? '
            'It will no longer appear in the active category list.',
          ),
          actions: [
            pos_ui.SecondaryButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(context.tr('Cancel')),
            ),
            pos_ui.DangerButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(context.tr('Deactivate')),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isSaving = true);

    try {
      await ref
          .read(productsRepositoryProvider)
          .deleteCategory(categoryId: category.id);

      if (!mounted) return;

      await ref.read(productsControllerProvider.notifier).refresh();

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('"${category.name}" deactivated')));
    } catch (e) {
      if (!mounted) return;

      final message =
          e is ApiException ? e.message : 'Could not deactivate category';

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.tr(message))));
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(productsControllerProvider);
    final branch = ref.watch(currentBranchProvider);
    final canModify = SubscriptionActionGuard.canModify(ref);

    return Scaffold(
      appBar: PageAppBar(title: Text(context.tr('Manage Categories'))),
      body: PageContent(
        maxWidth: 1000,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                if (branch != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Branch: ${branch.name}',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _nameController,
                        enabled: !_isSaving && canModify,
                        textInputAction: TextInputAction.done,
                        onSubmitted:
                            canModify ? (_) => _createCategory() : null,
                        decoration: InputDecoration(
                          labelText: context.tr('Category name'),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    pos_ui.PrimaryButton(
                      onPressed:
                          _isSaving || !canModify ? null : _createCategory,
                      isLoading: _isSaving,
                      child: Text(context.tr('Add')),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Expanded(
                  child: switch (state) {
                    ProductsLoading() => const Center(
                        child: CircularProgressIndicator(),
                      ),
                    ProductsError(:final message) => Center(
                        child: Text(context.tr(message)),
                      ),
                    ProductsLoaded(:final categories) => categories.isEmpty
                        ? Center(child: Text(context.tr('No categories yet')))
                        : ListView.separated(
                            itemCount: categories.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final category = categories[index];
                              final isGlobal = category.branchId == null;

                              return ListTile(
                                leading: const Icon(Icons.category_outlined),
                                title: Text(category.name),
                                subtitle: Text(
                                  'Sort order: ${category.sortOrder}'
                                  '${isGlobal ? ' • Global' : ''}',
                                ),
                                trailing: isGlobal
                                    ? Chip(label: Text(context.tr('Global')))
                                    : Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          pos_ui.IconButton(
                                            tooltip: context.tr('Edit'),
                                            onPressed: _isSaving || !canModify
                                                ? null
                                                : () => _editCategory(category),
                                            icon: const Icon(
                                              Icons.edit_outlined,
                                            ),
                                          ),
                                          pos_ui.IconButton(
                                            tooltip: context.tr('Deactivate'),
                                            onPressed: _isSaving || !canModify
                                                ? null
                                                : () => _deactivateCategory(
                                                      category,
                                                    ),
                                            icon: const Icon(
                                              Icons.delete_outline,
                                            ),
                                          ),
                                        ],
                                      ),
                              );
                            },
                          ),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryEditResult {
  const _CategoryEditResult({required this.name, required this.sortOrder});

  final String name;
  final int sortOrder;
}
