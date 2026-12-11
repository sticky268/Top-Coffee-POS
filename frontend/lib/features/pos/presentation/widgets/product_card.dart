import '../../../../core/theme/coffee_studio_theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/widgets/app_buttons.dart' as pos_ui;
import '../../domain/pos_models.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
    this.quantityInCart = 0,
    this.quantityLabel = 'in cart',
  });

  final PosProduct product;
  final VoidCallback onTap;
  final int quantityInCart;
  final String quantityLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currency = NumberFormat.currency(symbol: '\$');
    final studio = CoffeeStudioTheme.active(context);
    final priceLabel = product.hasVariants
        ? 'From ${currency.format(product.variants.map((v) => v.price).reduce((a, b) => a < b ? a : b))}'
        : currency.format(product.price);
    final radius = BorderRadius.circular(18);

    return Tooltip(
      message: '${product.name} · $priceLabel',
      child: Material(
        color: studio
            ? CoffeeStudioTheme.accentSurface(context, product.id)
            : theme.colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: quantityInCart > 0
                ? theme.colorScheme.primary
                : theme.colorScheme.outlineVariant,
            width: quantityInCart > 0 ? 1.8 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: pos_ui.ActionSurface(
          borderRadius: radius,
          onTap: onTap,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 190;
              final imageCacheWidth = (constraints.maxWidth *
                      MediaQuery.devicePixelRatioOf(context))
                  .ceil()
                  .clamp(1, 1024);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                theme.colorScheme.primaryContainer,
                                theme.colorScheme.surfaceContainerLow,
                              ],
                            ),
                          ),
                          child: product.imageUrl?.isNotEmpty == true
                              ? Image.network(
                                  product.imageUrl!,
                                  fit: BoxFit.cover,
                                  cacheWidth: imageCacheWidth,
                                  errorBuilder: (_, __, ___) =>
                                      const _ProductPlaceholder(),
                                )
                              : const _ProductPlaceholder(),
                        ),
                        if (quantityInCart > 0)
                          Positioned(
                            top: 8,
                            right: 8,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.16),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 5,
                                ),
                                child: Text(
                                  '$quantityInCart $quantityLabel',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onPrimary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      compact ? 9 : 11,
                      compact ? 7 : 9,
                      compact ? 9 : 11,
                      compact ? 8 : 10,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontSize: compact ? 13 : 14,
                            fontWeight: FontWeight.w700,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                priceLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontSize: compact ? 12 : 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(5),
                                child: Icon(
                                  product.hasVariants
                                      ? Icons.tune_rounded
                                      : Icons.add_rounded,
                                  size: compact ? 17 : 19,
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ProductPlaceholder extends StatelessWidget {
  const _ProductPlaceholder();

  @override
  Widget build(BuildContext context) => Center(
        child: Icon(
          Icons.local_cafe_rounded,
          size: 36,
          color: Theme.of(context)
              .colorScheme
              .onPrimaryContainer
              .withValues(alpha: 0.65),
        ),
      );
}
