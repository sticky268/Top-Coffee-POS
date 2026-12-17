import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_buttons.dart' as pos_ui;
import '../application/inventory_list_controller.dart';
import '../data/ingredient_impact.dart';

/// Queries only when expanded, with at most 20 names shown per request.
/// It presents recorded dependencies, never a claim about servings available.
class IngredientImpactPanel extends ConsumerStatefulWidget {
  const IngredientImpactPanel({
    super.key, required this.ingredientId, required this.scope,
  });
  final int ingredientId;
  final InventoryScope scope;

  @override
  ConsumerState<IngredientImpactPanel> createState() => _IngredientImpactPanelState();
}

class _IngredientImpactPanelState extends ConsumerState<IngredientImpactPanel> {
  bool _expanded = false;
  int? _afterId;
  final List<int?> _history = [];

  @override
  Widget build(BuildContext context) {
    if (ref.watch(inventoryScopeProvider) != widget.scope) {
      return const SizedBox.shrink();
    }
    final query = (
      ingredientId: widget.ingredientId, scope: widget.scope, afterId: _afterId,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        pos_ui.SecondaryButton.icon(
          onPressed: () => setState(() => _expanded = !_expanded),
          icon: Icon(_expanded ? Icons.expand_less : Icons.expand_more),
          label: Text(_expanded
              ? context.tr('Hide products using this ingredient')
              : context.tr('Show products using this ingredient')),
        ),
        if (_expanded) ...[
          const SizedBox(height: 8),
          Text(
            context.tr('Includes optional modifiers. Recorded recipe links do not determine whether a product can be sold.'),
          ),
          const SizedBox(height: 8),
          ref.watch(ingredientImpactProvider(query)).when(
            skipLoadingOnReload: false,
            loading: () => Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                const SizedBox.square(dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2)),
                const SizedBox(width: 12),
                Expanded(child: Text(context.tr('Checking recipe links…'))),
              ]),
            ),
            error: (error, stack) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('Could not load recipe links. Stock has not changed.')),
                pos_ui.OutlinedButton(
                  onPressed: () => ref.invalidate(ingredientImpactProvider(query)),
                  child: Text(context.tr('Retry recipe links')),
                ),
              ],
            ),
            data: (page) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (page.products.isEmpty)
                  Text(
                    context.tr('No active products in this branch have a recorded recipe link. Unrecorded recipes are not checked.'),
                  )
                else
                  ...page.products.map((product) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text('• ${product.name}'),
                  )),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: [
                    if (_history.isNotEmpty)
                      pos_ui.OutlinedButton(
                        onPressed: () => setState(() => _afterId = _history.removeLast()),
                        child: Text(context.tr('Previous products')),
                      ),
                    if (page.nextAfterId != null)
                      pos_ui.OutlinedButton(
                        onPressed: () => setState(() {
                          _history.add(_afterId);
                          _afterId = page.nextAfterId;
                        }),
                        child: Text(context.tr('Next products')),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
