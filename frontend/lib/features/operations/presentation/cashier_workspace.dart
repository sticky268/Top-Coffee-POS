import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart' as ui;
import '../../../core/widgets/app_status_badge.dart';
import '../../../core/offline/order_sync.dart';
import '../../dashboard/presentation/widgets/home_dashboard_layouts.dart';
import '../../dashboard/presentation/widgets/quick_actions_grid.dart';
import '../../../core/offline/order_sync_summary.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/auth_models.dart';
import '../../dashboard/presentation/widgets/dashboard_header.dart';
import '../data/operations_repository.dart';

class CashierWorkspace extends ConsumerWidget {
  const CashierWorkspace({super.key, required this.user});
  final AuthenticatedUser user;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shifts = ref.watch(shiftsProvider);
    final pending = ref.watch(pendingOrdersProvider);
    final open = shifts.asData?.value
        .where((s) => s['user_id'] == user.id && s['status'] == 'open')
        .toList();
    return Scaffold(
      body: SafeArea(
        child: ListView(
          key: const PageStorageKey('cashier-home-scroll-coffeeCounter'),
          padding: const EdgeInsets.all(16),
          children: [
            DashboardHeader(
              user: user,
              onLogout: () =>
                  ref.read(authControllerProvider.notifier).logout(),
            ),
            const SizedBox(height: 24),
            Text(
              context.tr('Cashier workspace'),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            _WorkspaceCard(
              icon: Icons.account_balance_wallet_outlined,
              tone: open == null
                  ? AppStatusTone.warning
                  : open.isEmpty
                      ? AppStatusTone.info
                      : AppStatusTone.success,
              title: open == null
                  ? context.tr('Check your shift')
                  : open.isEmpty
                      ? context.tr('Open your shift')
                      : context
                          .tr('Shift #{id} is open')
                          .replaceAll('{id}', open.first['id'].toString()),
              detail: context
                  .tr('Opening cash, cash movements and end-of-shift count'),
              route: '/operations',
            ),
            const SizedBox(height: 16),
            HomeTaskPanel(
                title: context.tr('Start here'),
                colorful: true,
                featureFirst: true,
                actions: [
                  if (user.hasPermission('orders.create')) ...[
                    QuickAction(
                        label: context.tr('New takeaway order'),
                        icon: Icons.shopping_bag_outlined,
                        onTap: () => context.go('/pos')),
                    QuickAction(
                        label: context.tr('Dine-in / tables'),
                        icon: Icons.table_restaurant_outlined,
                        onTap: () => context.go('/pos/select-table')),
                  ],
                  if (user.hasPermission('orders.view'))
                    QuickAction(
                        label: context.tr('Orders'),
                        icon: Icons.receipt_long_outlined,
                        onTap: () => context.go('/orders')),
                ]),
            const SizedBox(height: 16),
            pending.when(
              data: (orders) {
                final summary = OrderSyncSummary.fromOrders(orders);
                return _WorkspaceCard(
                  icon: summary.needsAttention
                      ? Icons.cloud_upload_outlined
                      : Icons.cloud_done_outlined,
                  tone: summary.needsReview > 0
                      ? AppStatusTone.error
                      : summary.waiting > 0
                          ? AppStatusTone.warning
                          : AppStatusTone.success,
                  title: context.tr('Saved orders'),
                  detail: summary.needsAttention
                      ? [
                          if (summary.needsReview > 0)
                            context.countLabel(
                                summary.needsReview,
                                '{count} saved order needs review',
                                '{count} saved orders need review'),
                          if (summary.waiting > 0)
                            context.countLabel(
                                summary.waiting,
                                '{count} saved order awaits confirmation',
                                '{count} saved orders await confirmation'),
                        ].join('\n')
                      : context.tr(summary.description),
                  route: '/pending-orders',
                );
              },
              loading: () => _WorkspaceCard(
                  icon: Icons.cloud_outlined,
                  tone: AppStatusTone.neutral,
                  title: context.tr('Saved orders'),
                  detail: context.tr('Checking saved orders…'),
                  route: '/pending-orders'),
              error: (_, __) => _WorkspaceCard(
                  icon: Icons.cloud_off_outlined,
                  tone: AppStatusTone.warning,
                  title: context.tr('Saved orders'),
                  detail: context.tr('Could not check saved orders'),
                  route: '/pending-orders'),
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkspaceCard extends StatelessWidget {
  const _WorkspaceCard(
      {required this.icon,
      required this.tone,
      required this.title,
      required this.detail,
      required this.route});
  final IconData icon;
  final AppStatusTone tone;
  final String title, detail, route;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final large = MediaQuery.textScalerOf(context).scale(14) > 20;
    return Card(
        child: ui.ActionSurface(
      onTap: () => context.go(route),
      child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              DecoratedBox(
                  decoration: BoxDecoration(
                      color: AppStatusColors.background(colors, tone),
                      borderRadius: BorderRadius.circular(AppRadius.small)),
                  child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Icon(icon,
                          color: AppStatusColors.foreground(colors, tone)))),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
              Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant),
            ]),
            Padding(
                padding:
                    EdgeInsets.only(left: large ? 0 : 52, top: AppSpacing.xs),
                child: Text(detail,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: colors.onSurfaceVariant))),
          ])),
    ));
  }
}
