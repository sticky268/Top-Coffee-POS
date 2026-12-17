import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:top_coffee_pos/core/widgets/page_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:top_coffee_pos/core/theme/app_tokens.dart';

import '../../../core/widgets/page_content.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/subscription/subscription_action_guard.dart';
import '../../../core/widgets/app_buttons.dart' as pos_ui;
import '../application/inventory_list_controller.dart';
import '../data/inventory_repository.dart';
import '../domain/inventory_models.dart';

class EditIngredientScreen extends ConsumerStatefulWidget {
  const EditIngredientScreen({super.key, required this.ingredient});

  final InventoryIngredient ingredient;

  @override
  ConsumerState<EditIngredientScreen> createState() =>
      _EditIngredientScreenState();
}

class _EditIngredientScreenState extends ConsumerState<EditIngredientScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  late final TextEditingController _thresholdController;

  List<InventoryUnit> _units = const [];
  InventoryUnit? _selectedUnit;

  bool _isLoadingUnits = true;
  bool _isSaving = false;
  String? _errorMessage;
  late bool _isActive;

  @override
  void initState() {
    super.initState();

    _nameController.text = widget.ingredient.name;
    _thresholdController = TextEditingController(
      text: widget.ingredient.reorderThreshold.toString(),
    );
    _isActive = widget.ingredient.isActive;

    _loadUnits();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _thresholdController.dispose();
    super.dispose();
  }

  Future<void> _loadUnits() async {
    try {
      final repository = ref.read(inventoryRepositoryProvider);
      final units = await repository.getUnits();

      if (!mounted) return;

      InventoryUnit? selectedUnit;

      for (final unit in units) {
        if (unit.id == widget.ingredient.unit.id) {
          selectedUnit = unit;
          break;
        }
      }

      setState(() {
        _units = units;
        _selectedUnit = selectedUnit;
        _isLoadingUnits = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = error.toString();
        _isLoadingUnits = false;
      });
    }
  }

  Future<void> _save() async {
    if (!SubscriptionActionGuard.canModify(ref)) {
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedUnit == null) {
      setState(() {
        _errorMessage = 'Please select a unit.';
      });
      return;
    }

    final threshold = double.tryParse(_thresholdController.text.trim());

    if (threshold == null || threshold < 0) {
      setState(() {
        _errorMessage = 'Please enter a valid reorder threshold.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final repository = ref.read(inventoryRepositoryProvider);

      final updatedIngredient = await repository.updateIngredient(
        ingredientId: widget.ingredient.id,
        name: _nameController.text.trim(),
        unitId: _selectedUnit!.id,
        reorderThreshold: threshold,
        isActive: _isActive,
      );

      if (!mounted) return;

      ref.invalidate(inventoryListControllerProvider);

      Navigator.of(context).pop(updatedIngredient);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
        _errorMessage = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PageAppBar(title: Text(context.tr('Edit Ingredient'))),
      body: PageContent(
        form: true,
        maxWidth: 800,
        child: _isLoadingUnits
            ? const Center(child: CircularProgressIndicator())
            : _units.isEmpty
                ? _buildNoUnitsState()
                : _buildForm(),
      ),
    );
  }

  Widget _buildNoUnitsState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.warning_amber_outlined, size: 48),
            const SizedBox(height: 16),
            Text(
              context.tr(_errorMessage ?? 'No units are available.'),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            pos_ui.PrimaryButton.icon(
              onPressed: _loadUnits,
              icon: const Icon(Icons.refresh),
              label: Text(context.tr('Retry')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm() {
    final canModify = SubscriptionActionGuard.canModify(ref);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.tr('Ingredient Details'),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _nameController,
                  enabled: !_isSaving && canModify,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: context.tr('Ingredient Name'),
                    hintText: context.tr('e.g. Coffee Beans'),
                    prefixIcon: const Icon(Icons.inventory_2_outlined),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Ingredient name is required.';
                    }

                    if (value.trim().length > 255) {
                      return 'Ingredient name is too long.';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<InventoryUnit>(
                  borderRadius: const BorderRadius.all(
                      Radius.circular(AppRadius.control)),
                  initialValue: _selectedUnit,
                  decoration: InputDecoration(
                    labelText: context.tr('Unit'),
                    prefixIcon: const Icon(Icons.straighten_outlined),
                    border: const OutlineInputBorder(),
                  ),
                  items: _units.map((unit) {
                    return DropdownMenuItem<InventoryUnit>(
                      value: unit,
                      child: Text('${unit.name} (${unit.abbreviation})'),
                    );
                  }).toList(),
                  onChanged: _isSaving || !canModify
                      ? null
                      : (unit) {
                          setState(() {
                            _selectedUnit = unit;
                          });
                        },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _thresholdController,
                  enabled: !_isSaving && canModify,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: context.tr('Reorder Threshold'),
                    hintText: 'e.g. 2',
                    prefixIcon: const Icon(Icons.warning_amber_outlined),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final number = double.tryParse(value?.trim() ?? '');

                    if (number == null || number < 0) {
                      return 'Enter a valid threshold.';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  'When stock reaches this level, the ingredient will be '
                  'marked as low stock.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.tr('Active')),
                  subtitle: Text(
                    context.tr(
                        'Allow this ingredient to be used for inventory tracking.'),
                  ),
                  value: _isActive,
                  onChanged: _isSaving || !canModify
                      ? null
                      : (value) {
                          setState(() {
                            _isActive = value;
                          });
                        },
                ),
                const SizedBox(height: 8),
                Text(
                  'Current stock: ${widget.ingredient.currentStock.toStringAsFixed(3)} '
                  '${widget.ingredient.unit.abbreviation}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  context.tr(
                      'Current stock can only be changed through Stock Action.'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    context.tr(_errorMessage!),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: pos_ui.OutlinedButton(
                        onPressed: _isSaving
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: Text(context.tr('Cancel')),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: pos_ui.PrimaryButton(
                        onPressed: _isSaving || !canModify ? null : _save,
                        isLoading: _isSaving,
                        child: Text(context.tr('Save Changes')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
