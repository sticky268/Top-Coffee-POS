import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:top_coffee_pos/core/widgets/page_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/branch/current_branch_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_buttons.dart' as pos_ui;
import '../data/pos_repository.dart';
import '../application/cart_controller.dart';
import '../domain/pos_models.dart';

class SelectTableScreen extends ConsumerStatefulWidget {
  const SelectTableScreen({super.key, this.selectionOnly = false});

  final bool selectionOnly;

  @override
  ConsumerState<SelectTableScreen> createState() => _SelectTableScreenState();
}

class _SelectTableScreenState extends ConsumerState<SelectTableScreen> {
  List<PosTable> _tables = [];
  bool _isLoading = true;
  String? _error;
  VoidCallback? _routerListener;
  GoRouter? _router;
  int? _branchId;
  int _loadVersion = 0;

  // 0 = Auto, otherwise fixed column count.
  int _tableColumns = 0;

  Future<void> _loadTableLayoutPreference() async {
    final preferences = await SharedPreferences.getInstance();
    final savedColumns = preferences.getInt('pos_table_columns') ?? 0;

    if (!mounted) return;

    if ([0, 2, 3, 4, 5].contains(savedColumns)) {
      setState(() {
        _tableColumns = savedColumns;
      });
    }
  }

  Future<void> _saveTableLayoutPreference(int columns) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt('pos_table_columns', columns);
  }

  @override
  void initState() {
    super.initState();
    _branchId = ref.read(currentBranchProvider)?.id;
    _loadTableLayoutPreference();
    _loadTables();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final router = GoRouter.of(context);
    _router = router;

    if (_routerListener == null) {
      _routerListener = () {
        if (!mounted) return;

        final location = router.routerDelegate.currentConfiguration.uri.path;

        if (location == '/pos/select-table') {
          _loadTables();
        }
      };

      router.routerDelegate.addListener(_routerListener!);
    }
  }

  @override
  void dispose() {
    if (_routerListener != null) {
      _router?.routerDelegate.removeListener(_routerListener!);
    }

    super.dispose();
  }

  Future<void> _loadTables() async {
    final loadVersion = ++_loadVersion;
    final branchId = _branchId;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final tables =
          await ref.read(posRepositoryProvider).getTables(branchId: branchId);

      if (!mounted || loadVersion != _loadVersion || branchId != _branchId) {
        return;
      }

      final sortedTables = [...tables]..sort((a, b) {
          final aNumber =
              int.tryParse(a.name.replaceFirst(RegExp(r'^\D+'), '')) ?? 0;
          final bNumber =
              int.tryParse(b.name.replaceFirst(RegExp(r'^\D+'), '')) ?? 0;

          if (aNumber != bNumber) {
            return aNumber.compareTo(bNumber);
          }

          return a.name.compareTo(b.name);
        });

      setState(() {
        _tables = sortedTables;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted || loadVersion != _loadVersion || branchId != _branchId) {
        return;
      }

      setState(() {
        _isLoading = false;
        _error = 'Unable to load tables.';
      });
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'occupied':
        return 'Occupied';
      case 'reserved':
        return 'Reserved';
      default:
        return 'Available';
    }
  }

  Color _statusColor(BuildContext context, String status) {
    switch (status) {
      case 'occupied':
        return AppColors.semantic(context, AppColors.warning);
      case 'reserved':
        return AppColors.semantic(context, AppColors.info);
      default:
        return AppColors.semantic(context, AppColors.success);
    }
  }

  Future<void> _manageTable(PosTable table) async {
    if (table.status == 'available') {
      await _updateTableStatus(table, 'reserved');
      return;
    }

    if (table.status == 'reserved') {
      await _updateTableStatus(table, 'available');
    }
  }

  Future<void> _updateTableStatus(PosTable table, String status) async {
    try {
      await ref
          .read(posRepositoryProvider)
          .updateTable(tableId: table.id, status: status, branchId: _branchId);

      await _loadTables();
    } catch (e) {
      if (!mounted) return;

      _showTableMessage(
        title: context.tr('Unable to Update Table'),
        message: 'Could not update ${table.name}. Please try again.',
        icon: Icons.error_outline,
      );
    }
  }

  Future<void> _selectTable(PosTable table) async {
    if (table.status == 'available') {
      if (widget.selectionOnly) {
        context.pop(table);
        return;
      }
      final draft = ref.read(cartControllerProvider);
      if (!draft.isEmpty && draft.table?.id != table.id) {
        final choice = await showDialog<String>(
            context: context,
            builder: (dialogContext) => AlertDialog(
                  title: Text(context.tr('You have an unfinished order')),
                  content: Text(
                      'Use its items for ${table.name}, or start an empty order? Starting empty discards the unfinished cart.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: Text(context.tr('Cancel'))),
                    TextButton(
                        onPressed: () => Navigator.pop(dialogContext, 'empty'),
                        child: Text(context.tr('Start Empty'))),
                    FilledButton(
                        onPressed: () => Navigator.pop(dialogContext, 'use'),
                        child: Text(context.tr('Use Current Draft'))),
                  ],
                ));
        if (!mounted || choice == null) return;
        if (choice == 'empty') {
          ref.read(cartControllerProvider.notifier).clear();
        }
      }
      ref.read(cartControllerProvider.notifier).selectTable(table);
      context.go('/pos', extra: table);
      return;
    }

    if (table.status == 'occupied' && table.activeOrderId != null) {
      if (widget.selectionOnly) {
        _showTableMessage(
            title: context.tr('Table already has an order'),
            message:
                context.tr('Choose an available table. Open occupied tables from Dine-in to edit their saved order.'),
            icon: Icons.info_outline);
        return;
      }
      context.push('/pos/open-order/${table.activeOrderId}');
      return;
    }

    if (table.status == 'reserved') {
      _showTableMessage(
        title: context.tr('Table Reserved'),
        message: '${table.name} is currently reserved.',
        icon: Icons.event_seat,
      );
      return;
    }

    if (table.status == 'occupied' && table.activeOrderId == null) {
      _showTableMessage(
        title: context.tr('Table Occupied'),
        message:
            '${table.name} is marked as occupied, but there is no active order.',
        icon: Icons.warning_amber_rounded,
      );
    }
  }

  void _showTableMessage({
    required String title,
    required String message,
    required IconData icon,
  }) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(icon),
              const SizedBox(width: 8),
              Expanded(child: Text(title)),
            ],
          ),
          content: Text(context.tr(message)),
          actions: [
            pos_ui.SecondaryButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(context.tr('OK')),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(currentBranchProvider, (previous, next) {
      if (previous?.id == next?.id) return;
      _branchId = next?.id;
      ++_loadVersion;
      if (mounted) {
        setState(() {
          _tables = [];
          _isLoading = true;
          _error = null;
        });
      }
      _loadTables();
    });

    return Scaffold(
      appBar: PageAppBar(
        title: Text(context
            .tr(widget.selectionOnly ? 'Select Table' : 'Dine-in Tables')),
        actions: [
          pos_ui.IconButton(
            tooltip: context.tr('Refresh'),
            onPressed: _isLoading ? null : _loadTables,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildToolbar(context),
          const Divider(height: 1),
          Expanded(child: _buildContent(context)),
        ],
      ),
      floatingActionButton: _tables.isEmpty || _isLoading
          ? null
          : FloatingActionButton.extended(
              onPressed: () {
                context.push('/tables');
              },
              icon: const Icon(Icons.table_restaurant),
              label: Text(context.tr('Manage Tables')),
            ),
    );
  }

  Widget _buildToolbar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _LegendItem(
            color: AppColors.semantic(context, AppColors.success),
            label: context.tr('Available'),
          ),
          _LegendItem(
            color: AppColors.semantic(context, AppColors.warning),
            label: context.tr('Occupied'),
          ),
          _LegendItem(
            color: AppColors.semantic(context, AppColors.info),
            label: context.tr('Reserved'),
          ),
          const SizedBox(width: 8),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(
                context.tr('Table Layout:'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              DropdownButton<int>(
                value: _tableColumns,
                underline: const SizedBox.shrink(),
                items: [
                  DropdownMenuItem(value: 0, child: Text(context.tr('Auto'))),
                  DropdownMenuItem(value: 2, child: Text(context.tr('2 Columns'))),
                  DropdownMenuItem(value: 3, child: Text(context.tr('3 Columns'))),
                  DropdownMenuItem(value: 4, child: Text(context.tr('4 Columns'))),
                  DropdownMenuItem(value: 5, child: Text(context.tr('5 Columns'))),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _tableColumns = value;
                  });
                  _saveTableLayoutPreference(value);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 16),
            Text(context.tr(_error!)),
            const SizedBox(height: 16),
            pos_ui.OutlinedButton.icon(
              onPressed: _loadTables,
              icon: const Icon(Icons.refresh),
              label: Text(context.tr('Try Again')),
            ),
          ],
        ),
      );
    }

    if (_tables.isEmpty) {
      return Center(child: Text(context.tr('No tables available.')));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final SliverGridDelegate gridDelegate;

        if (_tableColumns == 0) {
          const maxCardWidth = 190.0;

          gridDelegate = const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: maxCardWidth,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 0.55,
          );
        } else {
          gridDelegate = SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: _tableColumns,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 0.55,
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          gridDelegate: gridDelegate,
          itemCount: _tables.length,
          itemBuilder: (context, index) {
            final table = _tables[index];

            if (!table.isActive) {
              return const SizedBox.shrink();
            }

            return _SelectTableCard(
              table: table,
              statusLabel: context.tr(_statusLabel(table.status)),
              statusColor: _statusColor(context, table.status),
              enabled: true,
              onTap: () => _selectTable(table),
              onManage: () => _manageTable(table),
            );
          },
        );
      },
    );
  }
}

class _SelectTableCard extends StatelessWidget {
  const _SelectTableCard({
    required this.table,
    required this.statusLabel,
    required this.statusColor,
    required this.enabled,
    required this.onTap,
    required this.onManage,
  });

  final PosTable table;
  final String statusLabel;
  final Color statusColor;
  final bool enabled;
  final VoidCallback onTap;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final cardBackgroundColor = switch (table.status) {
      'occupied' => AppColors.tint(context, AppColors.warning),
      'reserved' => AppColors.tint(context, AppColors.info),
      _ => AppColors.tint(context, AppColors.success),
    };

    final actionLabel = switch (table.status) {
      'available' => 'Start Order',
      'occupied' when table.activeOrderId != null => 'Open Order',
      'occupied' => 'No Active Order',
      'reserved' => 'Reserved',
      _ => statusLabel,
    };

    return Card(
      color: cardBackgroundColor,
      clipBehavior: Clip.antiAlias,
      elevation: enabled ? 1 : 0,
      child: pos_ui.ActionSurface(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (table.status == 'available' || table.status == 'reserved')
                  Align(
                    alignment: Alignment.centerRight,
                    child: PopupMenuButton<String>(
                      onSelected: (_) => onManage(),
                      itemBuilder: (context) => [
                        PopupMenuItem<String>(
                          value: 'toggle_reservation',
                          child: Text(
                            table.status == 'reserved'
                                ? context.tr('Unreserve Table')
                                : context.tr('Reserve Table'),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 4),
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.table_restaurant,
                    size: 32,
                    color: statusColor,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  table.name,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '${table.capacity} ${context.tr(table.capacity == 1 ? 'seat' : 'seats')}',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
                if (table.section != null &&
                    table.section!.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    table.section!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr(actionLabel),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(label),
      ],
    );
  }
}
