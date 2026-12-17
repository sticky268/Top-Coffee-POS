import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:flutter/material.dart';
import '../../../core/widgets/studio_layout.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/branch/current_branch_provider.dart';
import '../../../core/widgets/page_app_bar.dart';
import '../../../core/widgets/page_content.dart';
import '../application/sales_reports_controller.dart';
import 'activity_report_screen.dart';
import 'branch_comparison_screen.dart';
import 'inventory_report_screen.dart';
import 'profit_report_screen.dart';
import 'reports_screen.dart';
import 'sales_history_screen.dart';
import 'trends_screen.dart';
import 'shift_reports_screen.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/application/auth_state.dart';
import '../../orders/presentation/orders_screen.dart';
import '../../audit_log/presentation/audit_log_screen.dart';
import '../../customers/presentation/customers_screen.dart';
import '../../expenses/presentation/expenses_screen.dart';

/// The menu opens without a network request; each report owns its loading state.
class ReportsHomeScreen extends ConsumerWidget {
  const ReportsHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branch = ref.watch(currentBranchProvider);
    final auth = ref.watch(authControllerProvider);
    final user = auth is AuthAuthenticated ? auth.user : null;
    void open(Widget page) {
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    }

    Widget group(String title, List<StudioAction> actions) => Padding(
        padding: const EdgeInsets.only(bottom: 28),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(context.tr(title),
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          StudioActionBoard(actions: actions),
        ]));
    return Scaffold(
      appBar: PageAppBar(title: Text(context.tr('Reports'))),
      body: PageContent(
          maxWidth: 1300,
          child: ListView(padding: const EdgeInsets.all(28), children: [
            Text(context.tr('Reports'),
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(
                branch?.name ?? context.tr('Choose a branch on the dashboard')),
            const SizedBox(height: 28),
            group('Sales & revenue', [
              StudioAction(
                  'Sales Reports',
                  'Daily and monthly sales',
                  Icons.calendar_month_outlined,
                  () => open(const SalesHistoryScreen())),
              StudioAction(
                  'Sales summary',
                  'Totals, payments and reconciliation',
                  Icons.bar_chart_rounded,
                  () => open(const ReportsScreen())),
              StudioAction(
                  'Sales trends',
                  'Daily and monthly momentum',
                  Icons.stacked_line_chart_rounded,
                  () => open(const ReportWorkspaceScreen(
                      kind: ReportWorkspace.trends))),
              StudioAction(
                  'Profit & product performance',
                  'Recipe costs, margins and top items',
                  Icons.pie_chart_outline,
                  () => open(const ReportWorkspaceScreen(
                      kind: ReportWorkspace.profit))),
              StudioAction(
                  'Branch comparison',
                  'Compare accessible branches',
                  Icons.store_outlined,
                  () => open(const ReportWorkspaceScreen(
                      kind: ReportWorkspace.branches))),
            ]),
            group('Operations', [
              StudioAction(
                  'Shift reports',
                  'Cash counts and differences',
                  Icons.fact_check_outlined,
                  () => open(const ShiftReportsScreen())),
              StudioAction(
                  'Time & cashier performance',
                  'Busy hours and staff activity',
                  Icons.schedule_outlined,
                  () => open(const ReportWorkspaceScreen(
                      kind: ReportWorkspace.activity))),
              StudioAction(
                  'Inventory report',
                  'Stock, waste and usage',
                  Icons.inventory_2_outlined,
                  () => open(const ReportWorkspaceScreen(
                      kind: ReportWorkspace.inventory))),
              if (user?.hasPermission('expenses.manage') ?? false)
                StudioAction('Expenses', 'Recorded business expenses',
                    Icons.receipt_outlined, () => open(const ExpensesScreen())),
              if (user?.hasPermission('orders.view') ?? false)
                StudioAction(
                    'Transactions',
                    'Order and payment details',
                    Icons.swap_horiz,
                    () =>
                        open(OrdersScreen(title: context.tr('Transactions')))),
              if (user?.hasPermission('audit.view') ?? false)
                StudioAction('Audit history', 'Who changed what and when',
                    Icons.history, () => open(const AuditLogScreen())),
            ]),
            if ((user?.hasPermission('customers.view') ?? false) ||
                (user?.hasPermission('customers.manage') ?? false))
              group('Customers', [
                StudioAction(
                    'Customers & points',
                    'Activity and loyalty history',
                    Icons.people_outline,
                    () => open(const CustomersScreen())),
              ]),
            Text(context.tr(
                'Reports include sales after they have synced successfully.')),
          ])),
    );
  }
}

enum ReportWorkspace { profit, branches, activity, inventory, trends }

/// Shared server-resolved dates and filters feed every analytical report.
class ReportWorkspaceScreen extends ConsumerWidget {
  const ReportWorkspaceScreen({super.key, required this.kind});
  final ReportWorkspace kind;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(salesReportsControllerProvider);
    final branch = ref.watch(currentBranchProvider)?.id;
    void filters() {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const ReportsScreen()));
    }

    return state.when(
      loading: () => Scaffold(
        appBar: PageAppBar(title: Text(context.tr('Loading report'))),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        appBar: PageAppBar(title: Text(context.tr('Report'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(context.tr(error.toString()), textAlign: TextAlign.center),
                FilledButton(
                  onPressed:
                      ref.read(salesReportsControllerProvider.notifier).refresh,
                  child: Text(context.tr('Retry')),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (report) {
        final query = ref
            .read(salesReportsControllerProvider.notifier)
            .query
            .forProfit(report);
        final key = ValueKey('$kind/$branch/${query.parameters(branch)}');
        void preset(String period) {
          final controller = ref.read(salesReportsControllerProvider.notifier);
          controller.select(controller.query.periodSelection(period));
        }

        final selected =
            ref.read(salesReportsControllerProvider.notifier).query.period;
        return switch (kind) {
          ReportWorkspace.trends =>
            TrendsScreen(key: key, query: query, branchId: branch),
          ReportWorkspace.profit => ProfitReportScreen(
              key: key,
              query: query,
              branchId: branch,
              onChangeFilters: filters,
              onPeriodChanged: preset,
              selectedPeriod: selected,
            ),
          ReportWorkspace.branches => BranchComparisonScreen(
              key: key,
              query: query,
              onChangeFilters: filters,
              onPeriodChanged: preset,
              selectedPeriod: selected,
            ),
          ReportWorkspace.activity => ActivityReportScreen(
              key: key,
              query: query,
              branchId: branch,
              onChangeFilters: filters,
              onPeriodChanged: preset,
              selectedPeriod: selected,
            ),
          ReportWorkspace.inventory => InventoryReportScreen(
              key: key,
              query: query,
              branchId: branch,
              onChangeFilters: filters,
              onPeriodChanged: preset,
              selectedPeriod: selected,
            ),
        };
      },
    );
  }
}
