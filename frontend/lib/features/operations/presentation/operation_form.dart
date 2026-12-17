import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:flutter/material.dart';
import 'package:top_coffee_pos/core/theme/app_tokens.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_exceptions.dart';
import 'operation_display.dart';

class OperationField {
  const OperationField(
    this.keyName,
    this.label, {
    this.initial = '',
    this.options,
    this.optionLabels = const {},
    this.number = false,
    this.optional = false,
  });
  final String keyName;
  final String label;
  final String initial;
  final List<String>? options;
  final Map<String, String> optionLabels;
  final bool number;
  final bool optional;
}

Future<bool?> showOperationForm(
  BuildContext context, {
  required String title,
  required List<OperationField> fields,
  required Future<void> Function(Map<String, dynamic>) save,
  String? explanation,
  num? expectedCash,
  num? expectedStock,
}) =>
    showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _OperationForm(
        title: title,
        fields: fields,
        save: save,
        explanation: explanation,
        expectedCash: expectedCash,
        expectedStock: expectedStock,
      ),
    );

class _OperationForm extends StatefulWidget {
  const _OperationForm({
    required this.title,
    required this.fields,
    required this.save,
    this.explanation,
    this.expectedCash,
    this.expectedStock,
  });
  final String title;
  final List<OperationField> fields;
  final Future<void> Function(Map<String, dynamic>) save;
  final String? explanation;
  final num? expectedCash;
  final num? expectedStock;
  @override
  State<_OperationForm> createState() => _OperationFormState();
}

class _OperationFormState extends State<_OperationForm> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, String> _selected = {};
  bool _busy = false;
  Map<String, dynamic>? _submitted;
  String? _error;
  @override
  void initState() {
    super.initState();
    for (final f in widget.fields) {
      if (f.options != null) {
        _selected[f.keyName] = f.options!.first;
      } else {
        _controllers[f.keyName] = TextEditingController(text: f.initial);
      }
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final values = <String, dynamic>{};
      for (final f in widget.fields) {
        final text = f.options != null
            ? _selected[f.keyName]!
            : _controllers[f.keyName]!.text.trim();
        if (text.isEmpty && f.optional) continue;
        values[f.keyName] = f.number ? num.parse(text) : text;
      }
      _submitted ??= values;
      await widget.save(_submitted!);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (e is ApiException &&
          e is! NetworkException &&
          e is! ServerException &&
          e is! UncertainOperationException) {
        _submitted = null;
      }
      if (mounted) {
        setState(() => _error = e is ApiException ? e.message : e.toString());
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_busy,
        child: AlertDialog(
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          title: Text(context.tr(widget.title)),
          content: SizedBox(
            width: 430,
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.explanation != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(context.tr(widget.explanation!)),
                      ),
                    if (widget.expectedCash != null) ...[
                      Text(
                        '${context.tr('Expected drawer cash (at refresh)')}: '
                        '${NumberFormat.currency(symbol: '\$').format(widget.expectedCash)}',
                      ),
                      if (num.tryParse(_controllers['counted_cash']?.text ?? '')
                          case final num counted
                          when counted.isFinite && counted >= 0)
                        Text(
                          cashDifferenceDescription(
                            ((counted * 100).round() -
                                    (widget.expectedCash! * 100).round()) /
                                100,
                            translate: context.tr,
                          ),
                        ),
                      const SizedBox(height: 16),
                    ],
                    for (final f in widget.fields)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: f.options != null
                            ? DropdownButtonFormField<String>(
                                borderRadius: const BorderRadius.all(
                                    Radius.circular(AppRadius.control)),
                                initialValue: _selected[f.keyName],
                                isExpanded: true,
                                decoration: InputDecoration(
                                    labelText: context.tr(f.label)),
                                items: f.options!
                                    .map(
                                      (o) => DropdownMenuItem(
                                        value: o,
                                        child: Text(
                                            context.tr(f.optionLabels[o] ?? o)),
                                      ),
                                    )
                                    .toList(),
                                onChanged: _busy || _submitted != null
                                    ? null
                                    : (v) => setState(
                                        () => _selected[f.keyName] = v!),
                              )
                            : TextFormField(
                                controller: _controllers[f.keyName],
                                onChanged: (f.keyName == 'counted_cash' &&
                                            widget.expectedCash != null) ||
                                        f.keyName == 'counted_stock'
                                    ? (_) => setState(() {})
                                    : null,
                                enabled: !_busy && _submitted == null,
                                decoration: InputDecoration(
                                    floatingLabelBehavior:
                                        FloatingLabelBehavior.always,
                                    helperMaxLines: 3,
                                    helperText: f.keyName == 'counted_stock'
                                        ? _stockPreview(context)
                                        : null,
                                    labelText: context.tr(f.label)),
                                keyboardType: f.number
                                    ? const TextInputType.numberWithOptions(
                                        decimal: true,
                                      )
                                    : TextInputType.text,
                                validator: (v) {
                                  final text = (v ?? '').trim();
                                  if (text.isEmpty) {
                                    return f.optional
                                        ? null
                                        : context.tr('Required');
                                  }
                                  if (f.number) {
                                    final number = num.tryParse(text);
                                    if (number == null ||
                                        !number.isFinite ||
                                        number < 0) {
                                      return context
                                          .tr('Enter a non-negative number');
                                    }
                                  }
                                  return null;
                                },
                              ),
                      ),
                    if (_error != null)
                      Text(
                        context.tr(_error!),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: _busy ? null : () => Navigator.of(context).pop(false),
              child: Text(context.tr('Cancel')),
            ),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: Text(context.tr(_busy ? 'Confirming…' : 'Confirm')),
            ),
          ],
        ),
      );

  String? _stockPreview(BuildContext context) {
    final expected = widget.expectedStock;
    if (expected == null) return null;
    final counted = num.tryParse(_controllers['counted_stock']!.text.trim());
    final format = NumberFormat('#,##0.######');
    final current =
        '${context.tr('Current stock')}  ${format.format(expected)}';
    if (counted == null || !counted.isFinite || counted < 0) return current;
    final change = counted - expected;
    return '$current  →  ${format.format(counted)}  (${change > 0 ? '+' : ''}${format.format(change)})';
  }
}
