import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/branch/current_branch_provider.dart';
import '../../../auth/data/auth_repository.dart';

class OpenOrderDiscountControls extends ConsumerStatefulWidget {
  const OpenOrderDiscountControls({
    required this.subtotal,
    required this.discountTotal,
    required this.selectedOffer,
    required this.onChanged,
    this.branchId,
    super.key,
  });

  final double subtotal;
  final double discountTotal;
  final Map<String, dynamic>? selectedOffer;
  final int? branchId;
  final void Function(double amount, Map<String, dynamic>? offer) onChanged;

  @override
  ConsumerState<OpenOrderDiscountControls> createState() =>
      _OpenOrderDiscountControlsState();
}

class _OpenOrderDiscountControlsState
    extends ConsumerState<OpenOrderDiscountControls> {
  bool _loading = false;
  bool _editing = false;
  String? _error;
  late final TextEditingController _controller = TextEditingController(
    text: widget.discountTotal > 0
        ? widget.discountTotal.toStringAsFixed(2)
        : '',
  );

  @override
  void didUpdateWidget(covariant OpenOrderDiscountControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.discountTotal != widget.discountTotal && !_editing) {
      _controller.text = widget.discountTotal > 0
          ? widget.discountTotal.toStringAsFixed(2)
          : '';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _chooseSavedDiscount() async {
    if (_loading) return;
    final branchId = widget.branchId ?? ref.read(currentBranchProvider)?.id;
    if (branchId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a branch before applying a discount.')),
      );
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await ref.read(apiClientProvider).request(
            (dio) => dio.get(
              '/menu/discounts',
              queryParameters: {'branch_id': branchId},
            ),
          );
      final offers = (response.data['data'] as List)
          .map((entry) => Map<String, dynamic>.from(entry as Map))
          .toList();
      if (!mounted) return;

      final selected = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (sheetContext) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                leading: const Icon(Icons.block_outlined),
                title: const Text('Remove saved discount'),
                onTap: () => Navigator.of(sheetContext).pop(<String, dynamic>{}),
              ),
              if (offers.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('No active saved discounts for this branch.'),
                ),
              for (final offer in offers)
                ListTile(
                  leading: const Icon(Icons.local_offer_outlined),
                  title: Text(offer['name']?.toString() ?? 'Discount'),
                  subtitle: Text(
                    (offer['value']?.toString() ?? '') +
                    (offer['type'] == 'percent' ? '%' : ' off') +
                    (offer['requires_manager'] == true
                        ? ' · manager approval required'
                        : ''),
                  ),
                  onTap: () => Navigator.of(sheetContext).pop(offer),
                ),
            ],
          ),
        ),
      );

      if (!mounted || selected == null) return;
      if (selected.isEmpty) {
        _controller.clear();
        widget.onChanged(0, null);
        setState(() => _editing = false);
        return;
      }

      final subtotalCents = (widget.subtotal * 100).round();
      final valueCents =
          ((num.tryParse(selected['value']?.toString() ?? '') ?? 0) * 100)
              .round();
      final discountCents = selected['type'] == 'percent'
          ? (subtotalCents * valueCents + 5000) ~/ 10000
          : valueCents;
      final amount = discountCents.clamp(0, subtotalCents) / 100;
      _controller.text = amount.toStringAsFixed(2);
      widget.onChanged(amount, selected);
      setState(() => _editing = false);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load saved discounts: ' + error.toString())),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyCustomDiscount() {
    final value = double.tryParse(_controller.text.trim());
    if (value == null || !value.isFinite || value < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid non-negative discount amount.')),
      );
      return;
    }
    widget.onChanged(value, null);
    setState(() => _editing = false);
    FocusScope.of(context).unfocus();
  }

  void _removeDiscount() {
    _controller.clear();
    widget.onChanged(0, null);
    setState(() => _editing = false);
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final selectedName = widget.selectedOffer?['name']?.toString();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  selectedName == null || selectedName.isEmpty
                      ? 'Discount'
                      : 'Discount · ' + selectedName,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (widget.discountTotal > 0)
                Text(
                  '-\$' + widget.discountTotal.toStringAsFixed(2),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _loading ? null : _chooseSavedDiscount,
            icon: _loading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.local_offer_outlined),
            label: Text(
              selectedName == null
                  ? 'Saved Discounts'
                  : 'Saved Discounts · Change',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Custom Discount',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          LayoutBuilder(
            builder: (context, constraints) {
              final field = SizedBox(
                height: 52,
                child: TextField(
                  controller: _controller,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    prefixText: '\$ ',
                    hintText: 'Enter amount...',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                  ),
                  onChanged: (_) {
                    if (!_editing) setState(() => _editing = true);
                  },
                  onSubmitted: (_) => FocusScope.of(context).unfocus(),
                ),
              );
              final apply = SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: _applyCustomDiscount,
                  icon: const Icon(Icons.check),
                  label: const Text('Apply'),
                ),
              );

              if (constraints.maxWidth < 390) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    field,
                    const SizedBox(height: 8),
                    apply,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: field),
                  const SizedBox(width: 8),
                  SizedBox(width: 120, child: apply),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: widget.discountTotal > 0 || _controller.text.isNotEmpty
                ? _removeDiscount
                : null,
            icon: const Icon(Icons.block_outlined),
            label: const Text('Remove Discount'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 4),
            Text(
              _error!,
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
            ),
          ],
        ],
      ),
    );
  }
}
