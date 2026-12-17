import 'package:top_coffee_pos/core/widgets/app_feedback.dart';
import 'app_status_badge.dart';
import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../receipt/customer_bill.dart';
import '../receipt/receipt_action_service.dart';
import 'app_buttons.dart' as pos_ui;
import 'cash_drawer_status.dart';

bool canIssueReceiptForOrderStatus(String status) => status == 'completed';

class ReceiptActionButtons extends ConsumerStatefulWidget {
  const ReceiptActionButtons({
    super.key,
    required this.orderId,
    this.autoPrint = false,
    this.showHeading = false,
  });

  final int orderId;
  final bool autoPrint;
  final bool showHeading;

  @override
  ConsumerState<ReceiptActionButtons> createState() =>
      _ReceiptActionButtonsState();
}

class _ReceiptActionButtonsState extends ConsumerState<ReceiptActionButtons> {
  bool _isPrinting = false;
  bool _isSharing = false;
  String? _printError;
  bool _requiresPaperCheck = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoPrint) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _printReceipt();
      });
    }
  }

  Future<void> _printReceipt({bool asCopy = false}) async {
    if (_isPrinting || _isSharing) return;

    setState(() {
      _isPrinting = true;
      _printError = null;
      _requiresPaperCheck = false;
    });
    try {
      if (asCopy && !await _confirmPrintCopy(context)) return;
      if (!mounted) return;
      await ref
          .read(receiptActionServiceProvider)
          .printReceipt(widget.orderId, asCopy: asCopy);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        appFeedback(
          context,
          tone: AppStatusTone.info,
          content: Text(
            context.tr('Receipt saved in Print Queue. Check its status.'),
          ),
          action: SnackBarAction(
            textColor: Theme.of(context).colorScheme.primary,
            label: context.tr('Queue'),
            onPressed: () => context.go('/print-queue'),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _requiresPaperCheck =
            error is ReceiptPrintException && error.requiresPaperCheck;
        _printError =
            'Payment is saved. ${_messageFor(error, 'Could not print receipt')}';
      });
    } finally {
      if (mounted) setState(() => _isPrinting = false);
    }
  }

  Future<void> _shareElectronicReceipt() async {
    if (_isPrinting || _isSharing) return;

    final shareOrigin = _shareOrigin(context);

    setState(() => _isSharing = true);
    try {
      await ref.read(receiptActionServiceProvider).shareElectronicReceipt(
            widget.orderId,
            sharePositionOrigin: shareOrigin,
          );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        appFeedback(
          context,
          content: Text(_messageFor(error, 'Could not create E-Receipt')),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _isPrinting || _isSharing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showHeading) ...[
          Text(
            context.tr('Receipt'),
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            context.tr('Print a paid receipt or share a PDF E-Receipt.'),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 12),
        ],
        if (_printError != null) ...[
          Semantics(liveRegion: true, child: Text(_printError!)),
          TextButton(
            onPressed: () => context.go('/print-queue'),
            child: Text(context.tr('Check Print Queue')),
          ),
          const SizedBox(height: 8),
        ],
        _DocumentButtonLayout(
          primary: pos_ui.OutlinedButton.icon(
            onPressed: busy
                ? null
                : _requiresPaperCheck
                    ? () => context.go('/print-queue')
                    : _printReceipt,
            isLoading: _isPrinting,
            icon: const Icon(Icons.print_outlined),
            label: Text(context.tr(_isPrinting
                ? 'Printing...'
                : _requiresPaperCheck
                    ? 'Check Paper'
                    : _printError != null
                        ? 'Retry Print'
                        : 'Print Receipt')),
          ),
          secondary: pos_ui.OutlinedButton.icon(
            onPressed: busy ? null : _shareElectronicReceipt,
            icon: _isSharing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.receipt_long_outlined),
            label: Text(context.tr(_isSharing ? 'Preparing...' : 'E-Receipt')),
          ),
        ),
        const SizedBox(height: 10),
        pos_ui.OutlinedButton.icon(
          onPressed: busy ? null : () => _printReceipt(asCopy: true),
          icon: const Icon(Icons.copy_outlined),
          label: Text(context.tr('Reprint')),
        ),
      ],
    );
  }
}

class BillActionButtons extends ConsumerStatefulWidget {
  const BillActionButtons({
    super.key,
    required this.bill,
    this.showHeading = false,
  });

  final CustomerBill bill;
  final bool showHeading;

  @override
  ConsumerState<BillActionButtons> createState() => _BillActionButtonsState();
}

class _BillActionButtonsState extends ConsumerState<BillActionButtons> {
  final _draftPrintId = const Uuid().v4();
  bool _isPrinting = false;
  bool _isSharing = false;

  Future<void> _printBill({bool asCopy = false}) async {
    if (_isPrinting || _isSharing) return;

    setState(() => _isPrinting = true);
    try {
      if (asCopy && !await _confirmPrintCopy(context)) return;
      if (!mounted) return;
      await ref
          .read(receiptActionServiceProvider)
          .printBill(widget.bill, draftId: _draftPrintId, asCopy: asCopy);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        appFeedback(
          context,
          tone: AppStatusTone.info,
          content:
              Text(context.tr('Bill saved in Print Queue. Check its status.')),
          action: SnackBarAction(
            textColor: Theme.of(context).colorScheme.primary,
            label: context.tr('Queue'),
            onPressed: () => context.go('/print-queue'),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        appFeedback(context,
            content: Text(_messageFor(error, 'Could not print bill'))),
      );
    } finally {
      if (mounted) setState(() => _isPrinting = false);
    }
  }

  Future<void> _shareElectronicBill() async {
    if (_isPrinting || _isSharing) return;

    final shareOrigin = _shareOrigin(context);

    setState(() => _isSharing = true);
    try {
      await ref
          .read(receiptActionServiceProvider)
          .shareElectronicBill(widget.bill, sharePositionOrigin: shareOrigin);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        appFeedback(context,
            content: Text(_messageFor(error, 'Could not create E-Bill'))),
      );
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _isPrinting || _isSharing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showHeading) ...[
          Text(
            context.tr('Customer Bill'),
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            widget.bill.isDraft
                ? context.tr(
                    'Preview for the customer before payment. This is marked Draft / Unpaid.')
                : context.tr(
                    'Give this unpaid bill to the customer before collecting payment.'),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 12),
        ],
        _DocumentButtonLayout(
          primary: pos_ui.OutlinedButton.icon(
            onPressed: busy ? null : _printBill,
            isLoading: _isPrinting,
            icon: const Icon(Icons.print_outlined),
            label: Text(context.tr(_isPrinting ? 'Printing...' : 'Print Bill')),
          ),
          secondary: pos_ui.OutlinedButton.icon(
            onPressed: busy ? null : _shareElectronicBill,
            icon: _isSharing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.picture_as_pdf_outlined),
            label: Text(context.tr(_isSharing ? 'Preparing...' : 'E-Bill')),
          ),
        ),
        const SizedBox(height: 10),
        pos_ui.OutlinedButton.icon(
          onPressed: busy ? null : () => _printBill(asCopy: true),
          icon: const Icon(Icons.copy_outlined),
          label: Text(context.tr('Reprint')),
        ),
      ],
    );
  }
}

class _DocumentButtonLayout extends StatelessWidget {
  const _DocumentButtonLayout({required this.primary, required this.secondary});

  final Widget primary;
  final Widget secondary;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 420) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [primary, const SizedBox(height: 10), secondary],
          );
        }

        return Row(
          children: [
            Expanded(child: primary),
            const SizedBox(width: 10),
            Expanded(child: secondary),
          ],
        );
      },
    );
  }
}

String _messageFor(Object error, String fallback) {
  if (error is StateError) {
    return error.message.toString();
  }
  return '$fallback: $error';
}

Rect? _shareOrigin(BuildContext context) {
  final renderBox = context.findRenderObject() as RenderBox?;
  return renderBox == null
      ? null
      : renderBox.localToGlobal(Offset.zero) & renderBox.size;
}

Future<void> showPaymentReceiptDialog({
  required BuildContext context,
  required int orderId,
  required String orderReference,
  Future<String?>? cashDrawerResult,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.check_circle_outline, size: 46),
      title: Text(context.tr('Payment completed')),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Order $orderReference is completed.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            CashDrawerStatus(result: cashDrawerResult),
            ReceiptActionButtons(orderId: orderId),
          ],
        ),
      ),
      actions: [
        pos_ui.PosActionButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(context.tr('Done')),
        ),
      ],
    ),
  );
}

Future<void> showLastReceiptDialog({
  required BuildContext context,
  required int orderId,
  required String orderReference,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.receipt_long_outlined, size: 42),
      title: Text(context.tr('Last Receipt')),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Order $orderReference', textAlign: TextAlign.center),
            const SizedBox(height: 20),
            ReceiptActionButtons(orderId: orderId),
          ],
        ),
      ),
      actions: [
        pos_ui.SecondaryButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(context.tr('Close')),
        ),
      ],
    ),
  );
}

Future<bool> _confirmPrintCopy(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('Print again?')),
        content: Text(
          context.tr(
              'Check existing paper first. Reprinting does not create another sale or payment.'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('Confirm')),
          ),
        ],
      ),
    ) ??
    false;
