import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:top_coffee_pos/core/widgets/page_app_bar.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/page_content.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_buttons.dart' as pos_ui;
import '../application/subscription_controller.dart';
import '../application/subscription_state.dart';
import '../domain/subscription_models.dart';

class SubscriptionScreen extends ConsumerWidget {
  const SubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(subscriptionControllerProvider);

    return Scaffold(
      appBar: PageAppBar(
        title: Text(context.tr('Subscription')),
        actions: [
          pos_ui.IconButton(
            tooltip: context.tr('Refresh'),
            onPressed: () {
              ref.read(subscriptionControllerProvider.notifier).refresh();
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: PageContent(
        maxWidth: 1000,
        child: switch (state) {
          SubscriptionLoading() => const Center(
              child: CircularProgressIndicator(),
            ),
          SubscriptionError(:final message) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 48),
                    const SizedBox(height: 16),
                    Text(context.tr(message), textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    pos_ui.PrimaryButton(
                      onPressed: () {
                        ref
                            .read(subscriptionControllerProvider.notifier)
                            .refresh();
                      },
                      child: Text(context.tr('Retry')),
                    ),
                  ],
                ),
              ),
            ),
          SubscriptionLoaded(:final subscription) => _SubscriptionContent(
              subscription: subscription,
            ),
        },
      ),
    );
  }
}

class _SubscriptionContent extends StatelessWidget {
  const _SubscriptionContent({required this.subscription});

  final SubscriptionDetails subscription;

  @override
  Widget build(BuildContext context) {
    final plan = subscription.plan;
    final branchUsage = subscription.branchUsage;
    final limit = branchUsage.limit;
    final overLimit = limit != null && branchUsage.current > limit;
    final usageLabel = limit == null
        ? context
            .tr('{count} branches · Plan required to add a branch')
            .replaceAll('{count}', branchUsage.current.toString())
        : '${branchUsage.current} / $limit branches';
    final status = subscription.subscription;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (subscription.isReadOnly)
          Card(
            child: ListTile(
              leading: Icon(
                status.isSuspended
                    ? Icons.pause_circle_outline
                    : Icons.warning_amber_rounded,
              ),
              title: Text(
                status.isSuspended
                    ? context.tr('Subscription suspended')
                    : context.tr('Subscription expired'),
              ),
              subtitle: Text(
                context.tr('The account is read-only until the subscription is restored.'),
              ),
            ),
          ),
        if (subscription.isReadOnly) const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('Current Plan'),
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text(
                  plan?.name ?? context.tr('No plan'),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                if (plan != null) ...[
                  const SizedBox(height: 4),
                  Text('${_formatPrice(plan.price)} / ${plan.billingInterval}'),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            leading: const Icon(Icons.account_tree_outlined),
            title: Text(context.tr('Branch Usage')),
            subtitle: Text(
              '$usageLabel${overLimit ? '\nOver plan limit. Contact your administrator before adding another branch.' : ''}',
            ),
            trailing: overLimit || branchUsage.remaining == null
                ? null
                : Text(
                    '${branchUsage.remaining} left',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.circle),
                title: Text(context.tr('Status')),
                trailing: Text(_formatStatus(status.status)),
              ),
              if (status.startedAt != null)
                ListTile(
                  leading: const Icon(Icons.play_arrow_outlined),
                  title: Text(context.tr('Started')),
                  trailing: Text(_formatDate(status.startedAt)),
                ),
              if (status.expiresAt != null)
                ListTile(
                  leading: const Icon(Icons.event_outlined),
                  title: Text(context.tr('Expires')),
                  trailing: Text(_formatDate(status.expiresAt)),
                ),
            ],
          ),
        ),
      ],
    );
  }

  static String _formatPrice(double price) {
    return '\$${price.toStringAsFixed(2)}';
  }

  static String _formatStatus(String status) {
    switch (status) {
      case 'trial':
        return 'Trial';
      case 'active':
        return 'Active';
      case 'expired':
        return 'Expired';
      case 'suspended':
        return 'Suspended';
      default:
        return status;
    }
  }

  static String _formatDate(DateTime? date) {
    if (date == null) return '-';

    return '${date.year}-${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }
}
