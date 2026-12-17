import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:flutter/material.dart';

import '../../../../core/widgets/app_buttons.dart' as pos_ui;
import 'checkout_summary.dart';

/// Payment summary and actions fit the review page as one bordered panel.
/// Checkout pages use inline mode so this panel scrolls with the order.
class CheckoutActions extends StatefulWidget {
  const CheckoutActions({
    super.key,
    required this.totalLabel,
    this.secondaryTotalLabel,
    this.qrCents = 0,
    this.maxHeight,
    this.inline = false,
    required this.enabled,
    required this.isSubmitting,
    required this.onComplete,
    this.onSave,
  });

  final String totalLabel;
  final String? secondaryTotalLabel;
  final int qrCents;
  final double? maxHeight;
  final bool inline;
  final bool enabled;
  final bool isSubmitting;
  final ValueChanged<bool> onComplete;
  final VoidCallback? onSave;

  @override
  State<CheckoutActions> createState() => _CheckoutActionsState();
}

class _CheckoutActionsState extends State<CheckoutActions> {
  bool _checking = false;

  String get _qrAmount => '\$${(widget.qrCents / 100).toStringAsFixed(2)}';

  Future<void> _complete(bool printReceipt) async {
    if (_checking || !widget.enabled || widget.isSubmitting) return;
    final cents = widget.qrCents;
    final total = widget.totalLabel;
    if (cents > 0) {
      final amount = _qrAmount;
      _checking = true;
      try {
        final received = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            scrollable: true,
            title: Text(context.tr('Confirm QR payment')),
            content: Text(context
                .tr('Check the merchant account for {amount} in QR payments for this sale. Only continue if the money has arrived. A customer screenshot is not proof of payment.')
                .replaceAll('{amount}', amount)),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialog, false),
                  child: Text(context.tr('Go back'))),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(printReceipt
                    ? context
                        .tr('Received {amount} · Print')
                        .replaceAll('{amount}', amount)
                    : context
                        .tr('Received {amount} · Complete')
                        .replaceAll('{amount}', amount)),
              ),
            ],
          ),
        );
        if (!mounted ||
            received != true ||
            widget.qrCents != cents ||
            widget.totalLabel != total ||
            !widget.enabled ||
            widget.isSubmitting) {
          return;
        }
      } finally {
        _checking = false;
      }
    }
    widget.onComplete(printReceipt);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = MediaQuery.sizeOf(context).height -
            MediaQuery.viewInsetsOf(context).bottom;
        final wide = constraints.maxWidth >= 700 &&
            MediaQuery.textScalerOf(context).scale(14) <= 20;
        final total = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CheckoutTotalCard(label: context.tr('Total due'), value: widget.totalLabel),
            if (widget.secondaryTotalLabel != null)
              Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(widget.secondaryTotalLabel!,
                          style: theme.textTheme.labelLarge))),
            if (widget.qrCents > 0 && widget.enabled)
              Text(
                  context
                      .tr('QR to confirm · {amount}')
                      .replaceAll('{amount}', _qrAmount),
                  style: theme.textTheme.titleSmall),
          ],
        );
        final buttonStyle = wide
            ? const ButtonStyle(
                fixedSize: WidgetStatePropertyAll(Size.fromHeight(56)))
            : null;
        final print = pos_ui.PrimaryButton.icon(
          style: buttonStyle,
          onPressed: widget.enabled && !widget.isSubmitting
              ? () => _complete(true)
              : null,
          isLoading: widget.isSubmitting,
          icon: const Icon(Icons.receipt_long_outlined, size: 20),
          label: Text(context.tr('Complete & Print')),
        );
        final complete = pos_ui.OutlinedButton.icon(
          style: buttonStyle,
          onPressed: widget.enabled && !widget.isSubmitting
              ? () => _complete(false)
              : null,
          icon: const Icon(Icons.check_circle_outline_rounded, size: 20),
          label: Text(context.tr('Complete Sale')),
        );
        final save = widget.onSave == null
            ? null
            : pos_ui.OutlinedButton.icon(
                style: buttonStyle,
                onPressed: widget.isSubmitting ? null : widget.onSave,
                icon: const Icon(Icons.save_outlined),
                label: Text(context.tr('Save Order')),
              );
        final content = Material(
          color: theme.colorScheme.surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                total,
                const SizedBox(height: 16),
                if (save != null) ...[
                  save,
                  const SizedBox(height: 10),
                ],
                print,
                const SizedBox(height: 10),
                complete,
              ],
            ),
          ),
        );
        if (widget.inline) return content;
        return ConstrainedBox(
          constraints:
              BoxConstraints(maxHeight: widget.maxHeight ?? height * 0.48),
          child: SingleChildScrollView(child: content),
        );
      },
    );
  }
}
