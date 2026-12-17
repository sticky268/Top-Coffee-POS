import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/studio_layout.dart';
import 'studio_dashboard_cards.dart';
import '../../../../core/widgets/app_buttons.dart' as pos_ui;
import '../../domain/dashboard_models.dart';
import 'quick_actions_grid.dart';
import 'recent_orders_section.dart';
import 'sales_overview_chart.dart';

/// Dashboard presentation for authorized actions and live dashboard data.
class HomeDashboardLayouts extends StatelessWidget {
  const HomeDashboardLayouts(
      {super.key,
      required this.stats,
      required this.actions,
      required this.recentOrders,
      required this.salesOverview});

  final DashboardStats stats;
  final List<QuickAction> actions;
  final List<RecentOrder> recentOrders;
  final List<SalesDataPoint> salesOverview;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final work = [
        ...actions.where((a) => a.label == 'New Order'),
        ...actions.where((a) => a.label != 'New Order'),
      ];

      return Column(
          key: const ValueKey('dashboard-coffeeCounter'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StudioDashboardMetrics(stats: stats),
            const SizedBox(height: 24),
            if (work.isNotEmpty)
              StudioDashboardActions(actions: work)
            else ...[
              Text(context.tr('Quick Actions'),
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              StudioActionBoard(actions: [
                for (final a in work)
                  StudioAction(
                      a.label, 'Open ${a.label.toLowerCase()}', a.icon, a.onTap)
              ]),
            ],
            const SizedBox(height: 28),
            if (constraints.maxWidth > 900 && scale <= 1.3)
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: _chart()),
                const SizedBox(width: 20),
                Expanded(child: _orders()),
              ])
            else ...[_chart(), const SizedBox(height: 20), _orders()],
          ]);
    });
  }

  Widget _chart() => _HomePanel(
      title: 'Sales Overview — Last 7 Days',
      child: SalesOverviewChart(
          data: salesOverview,
          height: 190,
          barColor: AppColors.ready,
          latestBarColor: AppColors.caramel));
  Widget _orders() => _HomePanel(
      title: 'Recent Orders', child: RecentOrdersSection(orders: recentOrders));
}

class HomeTaskPanel extends StatelessWidget {
  const HomeTaskPanel(
      {super.key,
      required this.title,
      required this.actions,
      required this.colorful,
      this.featureFirst = false});
  final String title;
  final List<QuickAction> actions;
  final bool colorful, featureFirst;
  @override
  Widget build(BuildContext context) => _HomePanel(
      title: title,
      child: _ActionTiles(
          actions: actions, colorful: colorful, featureFirst: featureFirst));
}

class _HomePanel extends StatelessWidget {
  const _HomePanel({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border:
              Border.all(color: Theme.of(context).colorScheme.outlineVariant),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(context.tr(title),
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            child,
          ]),
        ),
      );
}

class _ActionTiles extends StatelessWidget {
  const _ActionTiles(
      {required this.actions,
      required this.colorful,
      this.featureFirst = false});
  final List<QuickAction> actions;
  final bool colorful;
  final bool featureFirst;
  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final columns = (constraints.maxWidth / (scale > 1.4 ? 240 : 165))
            .floor()
            .clamp(1, colorful ? 2 : 4);
        final width = (constraints.maxWidth - 12 * (columns - 1)) / columns;
        // New Order is always the largest shortcut in Coffee Counter.
        final featured = featureFirst
            ? actions
                .where((action) => action.label.startsWith('New '))
                .firstOrNull
            : null;
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (featured != null) ...[
                _HomeAction(
                    action: featured, colorful: colorful, featured: true),
                const SizedBox(height: 12),
              ],
              Wrap(spacing: 12, runSpacing: 12, children: [
                for (final action
                    in actions.where((action) => action != featured))
                  SizedBox(
                      width: width,
                      child: _HomeAction(action: action, colorful: colorful)),
              ]),
            ]);
      });
}

class _HomeAction extends StatelessWidget {
  const _HomeAction(
      {required this.action, required this.colorful, this.featured = false});
  final QuickAction action;
  final bool colorful, featured;
  Color get color => switch (action.label) {
        'New Order' || 'Inventory' => const Color(0xFF168372),
        'Daily Operations' => const Color(0xFFA96700),
        'Orders' || 'Customers' => const Color(0xFF146CB5),
        'Manage Menu' => const Color(0xFFC4594C),
        'Receipt Settings' => const Color(0xFFAD4C69),
        'Reports' => const Color(0xFF7555A6),
        _ => AppColors.info,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = action.label.startsWith('New ');
    final foreground = primary
        ? AppColors.white
        : theme.brightness == Brightness.dark
            ? Color.lerp(color, AppColors.white, .45)!
            : color;
    final background = primary
        ? const Color(0xFF145A52)
        : colorful
            ? Color.alphaBlend(
                foreground.withValues(alpha: 0.17), theme.colorScheme.surface)
            : theme.colorScheme.surfaceContainerLow;
    return Semantics(
        button: true,
        child: Material(
          color: background,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: pos_ui.ActionSurface(
            key: ValueKey('home-action-${action.label}'),
            borderRadius: BorderRadius.circular(18),
            onTap: action.onTap,
            child: Padding(
              padding: EdgeInsets.all(featured ? 22 : 16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(action.icon,
                          size: featured ? 48 : 28, color: foreground),
                      const Spacer(),
                      Icon(Icons.arrow_forward_rounded,
                          size: 20, color: foreground),
                    ]),
                    SizedBox(height: featured ? 28 : 16),
                    Text(context.tr(action.label),
                        style: (featured
                                ? theme.textTheme.headlineSmall
                                : theme.textTheme.titleSmall)
                            ?.copyWith(
                                color: primary
                                    ? AppColors.white
                                    : theme.colorScheme.onSurface,
                                fontWeight: FontWeight.w700)),
                    if (featured) ...[
                      const SizedBox(height: 8),
                      Text(context.tr('Start a new sale'),
                          style: const TextStyle(color: AppColors.white)),
                    ],
                  ]),
            ),
          ),
        ));
  }
}
