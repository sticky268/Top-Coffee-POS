import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:flutter/material.dart';

import '../../../../core/widgets/app_buttons.dart' as pos_ui;
import '../../domain/managed_product_models.dart';

/// Shows a dialog to add ([initial] == null) or edit ([initial] != null)
/// a single variant. Returns the resulting variant, or null if cancelled.
/// This is local, unsaved form state — nothing is sent to the backend
/// until the parent Add/Edit Product form itself is submitted.
Future<ManagedProductVariant?> showVariantEditorDialog(
  BuildContext context, {
  ManagedProductVariant? initial,
}) {
  return showDialog<ManagedProductVariant>(
    context: context,
    builder: (context) => _VariantEditorDialog(initial: initial),
  );
}

class _VariantEditorDialog extends StatefulWidget {
  const _VariantEditorDialog({this.initial});

  final ManagedProductVariant? initial;

  @override
  State<_VariantEditorDialog> createState() => _VariantEditorDialogState();
}

class _VariantEditorDialogState extends State<_VariantEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _skuController;
  late final TextEditingController _priceDeltaController;
  late bool _isActive;
  late final TextEditingController _multiplierController;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _nameController = TextEditingController(text: initial?.name ?? '');
    _skuController = TextEditingController(text: initial?.sku ?? '');
    _priceDeltaController = TextEditingController(
      text: initial != null ? initial.priceDelta.toStringAsFixed(2) : '0.00',
    );
    _isActive = initial?.isActive ?? true;
    _multiplierController = TextEditingController(
      text: '${initial?.recipeMultiplier ?? 1}',
    );
  }

  @override
  void dispose() {
    _multiplierController.dispose();
    _nameController.dispose();
    _skuController.dispose();
    _priceDeltaController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final skuText = _skuController.text.trim();
    final base =
        widget.initial ?? const ManagedProductVariant(name: '', priceDelta: 0);

    final result = base.copyWith(
      name: _nameController.text.trim(),
      sku: skuText.isEmpty ? null : skuText,
      clearSku: skuText.isEmpty,
      priceDelta: double.parse(_priceDeltaController.text.trim()),
      isActive: _isActive,
      recipeMultiplier: double.parse(_multiplierController.text.trim()),
    );

    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initial == null ? context.tr('Add Variant') : context.tr('Edit Variant')),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                autofocus: true,
                decoration: InputDecoration(labelText: context.tr('Name')),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Enter a name'
                    : null,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _skuController,
                decoration: InputDecoration(labelText: context.tr('SKU (optional)')),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _priceDeltaController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                decoration: InputDecoration(
                  labelText: context.tr('Price adjustment'),
                  helperText: context.tr('Added to the base price — e.g. 0.50 or -0.25'),
                ),
                validator: (value) =>
                    double.tryParse((value ?? '').trim()) == null
                        ? 'Enter a valid amount'
                        : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _multiplierController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: context.tr('Recipe quantity multiplier'),
                  helperText:
                      context.tr('1 = base recipe, 1.5 = 50% more of each base ingredient'),
                ),
                validator: (value) {
                  final number = double.tryParse((value ?? '').trim());
                  return number == null ||
                          !number.isFinite ||
                          number <= 0 ||
                          number > 100
                      ? 'Enter a multiplier above 0 and at most 100'
                      : null;
                },
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.tr('Active')),
                value: _isActive,
                onChanged: (value) => setState(() => _isActive = value),
              ),
            ],
          ),
        ),
      ),
      actions: [
        pos_ui.SecondaryButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.tr('Cancel')),
        ),
        pos_ui.PrimaryButton(onPressed: _save, child: Text(context.tr('Save'))),
      ],
    );
  }
}
