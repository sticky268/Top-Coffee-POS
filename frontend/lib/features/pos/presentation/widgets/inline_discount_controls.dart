import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/branch/current_branch_provider.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/subscription/subscription_action_guard.dart';
import '../../../auth/application/auth_controller.dart';
import '../../../auth/application/auth_state.dart';
import '../../../menu/data/menu_repository.dart' show discountOffersProvider;
import '../../../menu/presentation/menu_editor_screen.dart';
import 'discount_offer_card.dart';

export '../../../menu/data/menu_repository.dart' show discountOffersProvider;

class InlineDiscountControls extends ConsumerStatefulWidget {
  const InlineDiscountControls(
      {super.key,
      required this.subtotal,
      required this.discountTotal,
      required this.selectedOffer,
      required this.onChanged,
      this.branchId});
  final double subtotal;
  final double discountTotal;
  final Map<String, dynamic>? selectedOffer;
  final int? branchId;
  final void Function(double, Map<String, dynamic>?) onChanged;

  @override
  ConsumerState<InlineDiscountControls> createState() =>
      _InlineDiscountControlsState();
}

class _InlineDiscountControlsState
    extends ConsumerState<InlineDiscountControls> {
  final _amount = TextEditingController();
  bool _expanded = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _change(double amount, Map<String, dynamic>? offer) {
    FocusScope.of(context).unfocus();
    _amount.text = offer == null && amount > 0 ? amount.toStringAsFixed(2) : '';
    setState(() => _error = null);
    widget.onChanged(amount, offer);
  }

  int? _customCents() {
    final raw = _amount.text.trim();
    final parts = raw.split('.');
    final fraction = parts.length == 2 ? parts.last : '';
    final cents = int.tryParse('${parts.first}${fraction.padRight(2, '0')}');
    if (!RegExp(r'^(?:\d+(?:\.\d{0,2})?|\.\d{1,2})$').hasMatch(raw) ||
        cents == null ||
        cents <= 0 ||
        cents > (widget.subtotal * 100).round()) {
      setState(() => _error =
          'Enter a positive USD amount up to the subtotal, with at most two decimals.');
      return null;
    }
    return cents;
  }

  void _apply() {
    final cents = _customCents();
    if (cents != null) _change(cents / 100, null);
  }

  bool _canSavePreset(int branch) {
    final auth = ref.watch(authControllerProvider);
    return auth is AuthAuthenticated &&
        auth.user.hasPermission('products.manage') &&
        ref.watch(currentBranchProvider)?.id == branch &&
        SubscriptionActionGuard.canModify(ref);
  }

  Future<void> _savePreset(int branch) async {
    final cents = _customCents();
    if (cents == null) return;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => MenuEditorScreen(
        section: 'Discounts',
        catalog: const {},
        preset: (branch: branch, amount: (cents / 100).toStringAsFixed(2)),
      ),
    ));
  }

  Widget _offers(int branch) {
    final provider = discountOffersProvider(branch);
    return ref.watch(provider).when(
        loading: () => const LinearProgressIndicator(),
        error: (error, _) => Column(children: [
              Text(context.tr('Could not load saved discounts.')),
              TextButton(
                  onPressed: () => ref.invalidate(provider),
                  child: Text(context.tr('Retry')))
            ]),
        data: (offers) {
          if (offers.isEmpty) {
            return Text(context.tr('No active offers for this branch.'));
          }
          return LayoutBuilder(builder: (context, box) {
            final columns =
                (box.maxWidth / MediaQuery.textScalerOf(context).scale(140))
                    .floor()
                    .clamp(1, 4);
            return Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final offer in offers)
                    SizedBox(
                        width: (box.maxWidth - AppSpacing.sm * (columns - 1)) /
                            columns,
                        child: DiscountOfferCard(
                            offer: offer,
                            selected:
                                widget.selectedOffer?['id'] == offer['id'],
                            // Both order models calculate the live savings from the offer.
                            onTap: () => _change(0, offer))),
                ]);
          });
        });
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.selectedOffer != null || widget.discountTotal > 0;
    final name = widget.selectedOffer?['name'] ?? context.tr('Discount');
    final branch = _expanded
        ? widget.branchId ??
            ref.watch(currentBranchProvider.select((b) => b?.id))
        : null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Semantics(
          expanded: _expanded,
          button: true,
          child: InkWell(
              onTap: () => setState(() {
                    _expanded = !_expanded;
                    _error = null;
                    _amount.text = active && widget.selectedOffer == null
                        ? widget.discountTotal.toStringAsFixed(2)
                        : '';
                  }),
              child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Row(children: [
                    const Icon(Icons.local_offer_outlined, size: 20),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                        child: Text(
                            active
                                ? '$name · -\$${widget.discountTotal.toStringAsFixed(2)}'
                                : context.tr('No discount'),
                            style: Theme.of(context).textTheme.titleSmall)),
                    Icon(_expanded ? Icons.expand_less : Icons.expand_more),
                  ])))),
      if (_expanded) ...[
        if (branch == null)
          Text(context.tr('Select a branch to see saved discounts.'))
        else
          _offers(branch),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(builder: (context, box) {
          final field = TextField(
              controller: _amount,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                  labelText: context.tr('Custom (USD)'),
                  border: const OutlineInputBorder(),
                  errorText: _error == null ? null : context.tr(_error!),
                  errorMaxLines: 10),
              onSubmitted: (_) => _apply());
          final apply =
              FilledButton(onPressed: _apply, child: Text(context.tr('Apply')));
          if (box.maxWidth < MediaQuery.textScalerOf(context).scale(260)) {
            return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  field,
                  const SizedBox(height: AppSpacing.sm),
                  apply
                ]);
          }
          return Row(children: [
            Expanded(child: field),
            const SizedBox(width: AppSpacing.sm),
            apply
          ]);
        }),
        if (branch != null && _canSavePreset(branch))
          OutlinedButton.icon(
            icon: const Icon(Icons.bookmark_add_outlined),
            label: Text(context.tr('Save as Preset')),
            onPressed: () => _savePreset(branch),
          ),
        if (active)
          TextButton(
              onPressed: () => _change(0, null),
              child: Text(context.tr('Remove discount'))),
        const SizedBox(height: AppSpacing.sm),
      ]
    ]);
  }
}
