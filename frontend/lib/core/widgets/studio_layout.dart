import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:flutter/material.dart';
import '../theme/coffee_studio_theme.dart';
import '../theme/app_surfaces.dart';
import '../theme/app_tokens.dart';

class StudioAction {
  const StudioAction(this.title, this.subtitle, this.icon, this.onTap);
  final String title, subtitle;
  final IconData icon;
  final VoidCallback? onTap;
}

/// Intrinsic-height tiles keep translated labels and enlarged text reachable.
class StudioActionBoard extends StatelessWidget {
  const StudioActionBoard(
      {super.key, required this.actions, this.featureFirst = false});
  final List<StudioAction> actions;
  final bool featureFirst;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final large = MediaQuery.textScalerOf(context).scale(14) > 20;
        final columns = (box.maxWidth / (large ? 280 : 230))
            .floor()
            .clamp(1, actions.isEmpty ? 1 : actions.length.clamp(1, 3));
        final width = (box.maxWidth - AppSpacing.lg * (columns - 1)) / columns;
        return Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.lg,
            children: [
              for (var index = 0; index < actions.length; index++)
                SizedBox(
                    width: width,
                    child: _StudioActionTile(
                        action: actions[index],
                        index: index,
                        featured: featureFirst && index == 0)),
            ]);
      });
}

class _StudioActionTile extends StatelessWidget {
  const _StudioActionTile(
      {required this.action, required this.index, required this.featured});
  final StudioAction action;
  final int index;
  final bool featured;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = featured ? Colors.white : theme.colorScheme.onSurface;
    final tone = switch (action.title) {
      'Combos' || 'New Order' || 'Inventory' => 0,
      'Items' || 'Manage Menu' => 1,
      'Categories' || 'Reports' => 2,
      'Modifiers' || 'Customers' || 'Orders' => 3,
      'Discounts' || 'Daily Operations' => 4,
      _ => index,
    };
    return Material(
      color: featured ? theme.colorScheme.primary : theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.featured),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: featured ? CoffeeStudioTheme.saleGradient : null,
          border: Border.all(
              color: featured
                  ? Colors.transparent
                  : theme.colorScheme.outlineVariant),
          borderRadius: BorderRadius.circular(AppRadius.featured),
        ),
        child: InkWell(
          onTap: action.onTap,
          borderRadius: BorderRadius.circular(AppRadius.panel),
          child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: featured
                              ? Colors.white.withValues(alpha: .14)
                              : CoffeeStudioTheme.accentInk(context, tone)
                                  .withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(AppRadius.panel),
                        ),
                        child: Icon(action.icon,
                            size: 32,
                            color: featured
                                ? Colors.white
                                : CoffeeStudioTheme.accentInk(context, tone)),
                      ),
                      const Spacer(),
                      if (featured)
                        const Icon(Icons.coffee_rounded,
                            size: 40, color: Color(0xFFF1C98C)),
                    ]),
                    const SizedBox(height: 20),
                    Text(context.tr(action.title),
                        style: theme.textTheme.titleLarge?.copyWith(
                            color: ink, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text(
                        action.subtitle ==
                                    'Open ${action.title.toLowerCase()}' &&
                                Localizations.localeOf(context).languageCode ==
                                    'km'
                            ? 'បើក ${context.tr(action.title)}'
                            : context.tr(action.subtitle),
                        style:
                            theme.textTheme.bodyMedium?.copyWith(color: ink)),
                    const SizedBox(height: 14),
                    Align(
                        alignment: Alignment.centerRight,
                        child: Icon(Icons.arrow_forward_rounded, color: ink)),
                  ])),
        ),
      ),
    );
  }
}

class StudioFormPanel extends StatelessWidget {
  const StudioFormPanel({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
        color: colors.surface,
        shape: AppSurfaces.shape(colors, radius: AppRadius.panel),
        child: Padding(padding: const EdgeInsets.all(20), child: child));
  }
}
