import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:flutter/material.dart';
import 'package:top_coffee_pos/core/theme/app_tokens.dart';

class ProductSearchField extends StatefulWidget {
  const ProductSearchField(
      {super.key, required this.onChanged, this.onSubmitted});
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;
  @override
  State<ProductSearchField> createState() => _ProductSearchFieldState();
}

class _ProductSearchFieldState extends State<ProductSearchField> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: TextField(
          controller: _controller,
          focusNode: _focus,
          onChanged: (value) {
            setState(() {});
            widget.onChanged(value);
          },
          onEditingComplete: widget.onSubmitted == null ? null : () {},
          onSubmitted: widget.onSubmitted == null
              ? null
              : (value) {
                  final code = value.trim();
                  if (code.isEmpty) return;
                  widget.onSubmitted!(code);
                  _controller.clear();
                  setState(() {});
                  widget.onChanged('');
                  _focus.requestFocus();
                },
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: context.tr('Search products or SKU'),
            hintText: widget.onSubmitted == null
                ? context.tr('Name or SKU')
                : context.tr('Scan SKU, then press Enter'),
            prefixIcon: const Icon(Icons.search_rounded, size: AppSizes.icon),
            suffixIcon: _controller.text.isEmpty
                ? null
                : IconButton(
                    tooltip: context.tr('Clear product search'),
                    onPressed: () {
                      _controller.clear();
                      widget.onChanged('');
                      setState(() {});
                      _focus.requestFocus();
                    },
                    icon: const Icon(Icons.close_rounded, size: AppSizes.icon),
                  ),
            constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          ),
        ),
      );
}
