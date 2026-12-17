import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:top_coffee_pos/core/widgets/page_app_bar.dart';

import 'package:flutter/material.dart';

import '../../../core/widgets/page_content.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../core/branch/current_branch_provider.dart';
import '../../../core/widgets/app_buttons.dart' as pos_ui;
import '../../pos/application/pos_catalog_controller.dart';
import '../../pos/domain/pos_models.dart';
import '../application/product_form_controller.dart';
import '../application/product_form_state.dart';
import '../application/products_controller.dart';
import '../domain/managed_product_models.dart';
import 'recipe_editor_screen.dart';
import 'product_photo_editor.dart';
import 'widgets/variant_editor_dialog.dart';

/// Bundled navigation arguments — passed via go_router's `extra`. The
/// category list is already loaded by ProductsController by the time this
/// screen is reached (from the Products list), so it's passed along
/// rather than re-fetched — reusing existing category data, per the
/// task's explicit instruction, rather than adding a second load.
class ProductFormArgs {
  const ProductFormArgs({required this.categories, this.initialProduct});

  final List<PosCategory> categories;

  /// null = Add Product mode. Non-null = Edit Product mode.
  final ManagedProduct? initialProduct;
}

class ProductFormScreen extends ConsumerStatefulWidget {
  const ProductFormScreen({super.key, required this.args});

  final ProductFormArgs args;

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _skuController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _basePriceController;

  int? _selectedCategoryId;
  bool _isActive = true;
  late List<ManagedProductVariant> _variants;
  XFile? _selectedImage;
  XFile? _sourceImage;
  ProductPhotoEdit? _photoEdit;
  bool _editingPhoto = false;

  bool get _isEditing => widget.args.initialProduct != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.args.initialProduct;
    _nameController = TextEditingController(text: initial?.name ?? '');
    _skuController = TextEditingController(text: initial?.sku ?? '');
    _descriptionController = TextEditingController(
      text: initial?.description ?? '',
    );
    _basePriceController = TextEditingController(
      text: initial != null ? initial.basePrice.toStringAsFixed(2) : '',
    );
    _selectedCategoryId = initial?.categoryId;
    _isActive = initial?.isActive ?? true;
    _variants = List.of(initial?.variants ?? const []);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _skuController.dispose();
    _descriptionController.dispose();
    _basePriceController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() => _editPhoto(choose: true);

  Future<void> _editPhoto({bool choose = false}) async {
    if (_editingPhoto ||
        ref.read(productFormControllerProvider) is ProductFormSaving) {
      return;
    }
    setState(() => _editingPhoto = true);
    try {
      final source = choose
          ? await ImagePicker().pickImage(source: ImageSource.gallery)
          : _sourceImage;
      if (source == null || !mounted) return;
      final edit = await Navigator.of(context).push<ProductPhotoEdit>(
        MaterialPageRoute(
            builder: (_) => ProductPhotoEditor(
                  source: source,
                  initialEdit: choose ? null : _photoEdit,
                )),
      );
      if (edit == null || !mounted) return;
      setState(() {
        _sourceImage = source;
        _photoEdit = edit;
        _selectedImage = XFile.fromData(edit.bytes,
            path: 'product-photo.png',
            name: 'product-photo.png',
            mimeType: 'image/png');
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(context.tr('Could not select a photo. Please try again.'))),
        );
      }
    } finally {
      if (mounted) setState(() => _editingPhoto = false);
    }
  }

  void _submit() {
    if (_editingPhoto ||
        ref.read(productFormControllerProvider) is ProductFormSaving) {
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.tr('Select a category'))));
      return;
    }

    final product = ManagedProduct(
      id: widget.args.initialProduct?.id,
      name: _nameController.text.trim(),
      sku: _skuController.text,
      description: _descriptionController.text,
      categoryId: _selectedCategoryId!,
      basePrice: double.parse(_basePriceController.text.trim()),
      isActive: _isActive,
      variants: _variants,
    );

    if (_isEditing) {
      // Editing never touches branch assignment — see
      // ProductsRepository.updateProduct()'s docblock for why: silently
      // reassigning an existing product's branches on every edit would be
      // a separate, unrelated behavior change.
      ref
          .read(productFormControllerProvider.notifier)
          .update(product.id!, product, imageFile: _selectedImage);
    } else {
      // Create the product for the currently selected branch.
      final currentBranch = ref.read(currentBranchProvider);
      final branchIds =
          currentBranch != null ? [currentBranch.id] : const <int>[];

      ref
          .read(productFormControllerProvider.notifier)
          .create(product, branchIds: branchIds, imageFile: _selectedImage);
    }
  }

  Future<void> _addVariant() async {
    final result = await showVariantEditorDialog(context);
    if (result != null && mounted) {
      setState(() => _variants = [..._variants, result]);
    }
  }

  Future<void> _editVariant(ManagedProductVariant variant) async {
    final result = await showVariantEditorDialog(context, initial: variant);
    if (result != null && mounted) {
      setState(() {
        _variants = [
          for (final v in _variants)
            if (v.formKey == variant.formKey) result else v,
        ];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final formState = ref.watch(productFormControllerProvider);
    final isSaving = formState is ProductFormSaving || _editingPhoto;
    final errorMessage =
        formState is ProductFormError ? formState.message : null;
    final theme = Theme.of(context);
    final currency = NumberFormat.currency(symbol: '\$');

    ref.listen<ProductFormState>(productFormControllerProvider, (
      previous,
      next,
    ) {
      if (next is ProductFormSuccess && previous is! ProductFormSuccess) {
        // Refreshes the same, still-alive ProductsController instance
        // underneath this pushed route — not a new fetch mechanism.
        ref.read(productsControllerProvider.notifier).refresh();

        ref.read(posCatalogControllerProvider.notifier).refresh();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditing ? context.tr('Product updated') : context.tr('Product created')),
          ),
        );
        Navigator.of(context).pop();
      }
    });

    return Scaffold(
      appBar:
          PageAppBar(title: Text(_isEditing ? context.tr('Edit Product') : context.tr('Add Product'))),
      body: PageContent(
        form: true,
        maxWidth: 800,
        child: SafeArea(
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (errorMessage != null) ...[
                  _ErrorBanner(message: errorMessage),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  controller: _nameController,
                  enabled: !isSaving,
                  decoration: InputDecoration(
                    labelText: context.tr('Product name'),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Enter a product name'
                      : null,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _skuController,
                  enabled: !isSaving,
                  decoration: InputDecoration(
                    labelText: context.tr('SKU (optional)'),
                    border: const OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  enabled: !isSaving,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: context.tr('Description (optional)'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _basePriceController,
                  enabled: !isSaving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: context.tr('Base price'),
                    prefixText: '\$ ',
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final parsed = double.tryParse((value ?? '').trim());
                    if (parsed == null) return 'Enter a valid price';
                    if (parsed < 0) return 'Price cannot be negative';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('Product Photo'), style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        height: 220,
                        width: double.infinity,
                        child: _photoEdit != null
                            ? Image.memory(_photoEdit!.bytes,
                                fit: BoxFit.contain)
                            : widget.args.initialProduct?.imageUrl != null
                                ? Image.network(
                                    widget.args.initialProduct!.imageUrl!,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, __, ___) => const Center(
                                        child: Icon(Icons.add_a_photo_outlined,
                                            size: 40)))
                                : const DecoratedBox(
                                    decoration:
                                        BoxDecoration(color: Color(0xFFF5F1EB)),
                                    child: Center(
                                        child: Icon(Icons.add_a_photo_outlined,
                                            size: 40))),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_sourceImage != null)
                      pos_ui.OutlinedButton.icon(
                        onPressed: isSaving ? null : () => _editPhoto(),
                        icon: const Icon(Icons.crop),
                        label: Text(context.tr('Adjust Photo')),
                      ),
                    pos_ui.OutlinedButton.icon(
                      onPressed: isSaving ? null : _pickImage,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: Text(
                        _selectedImage == null
                            ? context.tr('Choose Photo')
                            : context.tr('Change Photo'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  initialValue: _selectedCategoryId,
                  decoration: InputDecoration(
                    labelText: context.tr('Category'),
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    for (final category in widget.args.categories)
                      DropdownMenuItem(
                        value: category.id,
                        child: Text(category.name),
                      ),
                  ],
                  onChanged: isSaving
                      ? null
                      : (value) => setState(() => _selectedCategoryId = value),
                  validator: (value) =>
                      value == null ? 'Select a category' : null,
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.tr('Active')),
                  subtitle: Text(context.tr('Visible in the catalog when on')),
                  value: _isActive,
                  onChanged: isSaving
                      ? null
                      : (value) => setState(() => _isActive = value),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(context.tr('Variants'),
                        style: theme.textTheme.titleMedium),
                    pos_ui.SecondaryButton.icon(
                      onPressed: isSaving ? null : _addVariant,
                      icon: const Icon(Icons.add),
                      label: Text(context.tr('Add Variant')),
                    ),
                  ],
                ),
                if (_variants.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      context.tr('No variants — this product has a single price'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  Card(
                    child: Column(
                      children: [
                        for (final variant in _variants)
                          ListTile(
                            title: Text(variant.name),
                            subtitle: variant.isActive
                                ? null
                                : Text(context.tr('Disabled')),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${variant.priceDelta >= 0 ? '+' : ''}${currency.format(variant.priceDelta)}',
                                  style: theme.textTheme.bodyMedium,
                                ),
                                pos_ui.IconButton(
                                  icon: const Icon(Icons.edit_outlined),
                                  tooltip: context.tr('Edit variant'),
                                  onPressed: isSaving
                                      ? null
                                      : () => _editVariant(variant),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                if (_isEditing) ...[
                  const SizedBox(height: 16),
                  pos_ui.OutlinedButton.icon(
                    onPressed: isSaving
                        ? null
                        : () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => RecipeEditorScreen(
                                  product: widget.args.initialProduct!,
                                ),
                              ),
                            );
                          },
                    icon: const Icon(Icons.restaurant_menu_outlined),
                    label: Text(context.tr('Manage Recipe')),
                  ),
                ],
                const SizedBox(height: 24),
                pos_ui.PrimaryButton(
                  onPressed: isSaving ? null : _submit,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  isLoading: isSaving,
                  child: Text(_isEditing ? context.tr('Save Changes') : context.tr('Create Product')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline,
            color: theme.colorScheme.onErrorContainer,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.tr(message),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
