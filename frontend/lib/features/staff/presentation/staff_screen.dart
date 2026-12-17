import '../../../core/widgets/activation_badge.dart';
import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:top_coffee_pos/core/widgets/page_app_bar.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/page_content.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/subscription/subscription_action_guard.dart';
import '../../../core/widgets/app_buttons.dart' as pos_ui;
import '../../auth/application/auth_controller.dart';
import '../../auth/application/auth_state.dart';
import '../application/staff_list_controller.dart';
import '../application/staff_list_state.dart';
import '../domain/staff_models.dart';

class StaffScreen extends ConsumerStatefulWidget {
  const StaffScreen({super.key});

  @override
  ConsumerState<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends ConsumerState<StaffScreen> {
  final _searchController = TextEditingController();

  String? _selectedRole;
  int? _selectedBranchId;
  bool? _selectedActive;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _search() {
    return ref
        .read(staffListControllerProvider.notifier)
        .applySearch(_searchController.text);
  }

  Future<void> _refresh() {
    return ref.read(staffListControllerProvider.notifier).refresh();
  }

  Future<void> _setRole(String? role) async {
    setState(() {
      _selectedRole = role;
    });

    await ref.read(staffListControllerProvider.notifier).setRole(role);
  }

  Future<void> _setBranch(int? branchId) async {
    setState(() {
      _selectedBranchId = branchId;
    });

    await ref.read(staffListControllerProvider.notifier).setBranch(branchId);
  }

  Future<void> _setActive(bool? isActive) async {
    setState(() {
      _selectedActive = isActive;
    });

    await ref.read(staffListControllerProvider.notifier).setActive(isActive);
  }

  Future<void> _clearFilters() async {
    _searchController.clear();

    setState(() {
      _selectedRole = null;
      _selectedBranchId = null;
      _selectedActive = null;
    });

    await ref.read(staffListControllerProvider.notifier).clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    if (authState is! AuthAuthenticated) {
      return const Scaffold(
        body: PageContent(
          maxWidth: 1000,
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    final user = authState.user;

    if (!user.hasPermission('users.manage')) {
      return Scaffold(
        appBar: PageAppBar(title: Text(context.tr('Staff & Permissions'))),
        body: PageContent(
          maxWidth: 1000,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                context.tr('You do not have permission to manage staff.'),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
    }

    final canModify = SubscriptionActionGuard.canModify(ref);
    final state = ref.watch(staffListControllerProvider);

    return Scaffold(
      appBar: PageAppBar(
        title: Text(context.tr('Staff & Permissions')),
        actions: [
          pos_ui.IconButton(
            onPressed: canModify
                ? () async {
                    final created = await context.push<bool>('/staff/add');

                    if (created == true && mounted) {
                      await ref
                          .read(staffListControllerProvider.notifier)
                          .refresh();
                    }
                  }
                : null,
            icon: const Icon(Icons.person_add_outlined),
            tooltip: canModify
                ? context.tr('Add staff')
                : context.tr('Subscription is read-only'),
          ),
        ],
      ),
      body: PageContent(
        maxWidth: 1000,
        child: Column(
          children: [
            _buildSearch(),
            _buildFilters(user),
            Expanded(child: _buildBody(state)),
          ],
        ),
      ),
    );
  }

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => _search(),
        decoration: InputDecoration(
          hintText: context.tr('Search name, phone or email'),
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : pos_ui.IconButton(
                  onPressed: () async {
                    _searchController.clear();

                    await ref
                        .read(staffListControllerProvider.notifier)
                        .applySearch('');

                    if (mounted) {
                      setState(() {});
                    }
                  },
                  icon: const Icon(Icons.clear),
                ),
          border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
          ),
        ),
        onChanged: (_) {
          setState(() {});
        },
      ),
    );
  }

  Widget _buildFilters(dynamic user) {
    final branches = user.branches;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          DropdownButtonHideUnderline(
            child: DropdownButton<String?>(
              value: _selectedRole,
              hint: Text(context.tr('Role')),
              items: [
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text(context.tr('All roles')),
                ),
                DropdownMenuItem<String?>(
                    value: 'admin', child: Text(context.tr('Admin'))),
                DropdownMenuItem<String?>(
                  value: 'manager',
                  child: Text(context.tr('Manager')),
                ),
                DropdownMenuItem<String?>(
                  value: 'cashier',
                  child: Text(context.tr('Cashier')),
                ),
                DropdownMenuItem<String?>(
                  value: 'kitchen_staff',
                  child: Text(context.tr('Kitchen Staff')),
                ),
              ],
              onChanged: _setRole,
            ),
          ),
          const SizedBox(width: 16),
          DropdownButtonHideUnderline(
            child: DropdownButton<int?>(
              value: _selectedBranchId,
              hint: Text(context.tr('Branch')),
              items: [
                DropdownMenuItem<int?>(
                  value: null,
                  child: Text(context.tr('All branches')),
                ),
                ...branches.map(
                  (branch) => DropdownMenuItem<int?>(
                    value: branch.id,
                    child: Text(branch.name),
                  ),
                ),
              ],
              onChanged: _setBranch,
            ),
          ),
          const SizedBox(width: 16),
          DropdownButtonHideUnderline(
            child: DropdownButton<bool?>(
              value: _selectedActive,
              hint: Text(context.tr('Status')),
              items: [
                DropdownMenuItem<bool?>(
                    value: null, child: Text(context.tr('All status'))),
                DropdownMenuItem<bool?>(
                    value: true, child: Text(context.tr('Active'))),
                DropdownMenuItem<bool?>(
                    value: false, child: Text(context.tr('Inactive'))),
              ],
              onChanged: _setActive,
            ),
          ),
          if (_selectedRole != null ||
              _selectedBranchId != null ||
              _selectedActive != null ||
              _searchController.text.isNotEmpty) ...[
            const SizedBox(width: 8),
            pos_ui.SecondaryButton(
              onPressed: _clearFilters,
              child: Text(context.tr('Clear')),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBody(StaffListState state) {
    if (state is StaffListLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state is StaffListError) {
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 180),
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(context.tr(state.message),
                    textAlign: TextAlign.center),
              ),
            ),
          ],
        ),
      );
    }

    final loaded = state as StaffListLoaded;

    if (loaded.staff.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 180),
            const Icon(Icons.people_outline, size: 64),
            const SizedBox(height: 16),
            Center(child: Text(context.tr('No staff found'))),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification is ScrollUpdateNotification &&
              notification.metrics.pixels >=
                  notification.metrics.maxScrollExtent - 300) {
            ref.read(staffListControllerProvider.notifier).loadMore();
          }

          return false;
        },
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: loaded.staff.length + (loaded.isLoadingMore ? 1 : 0),
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            if (index >= loaded.staff.length) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              );
            }

            final staff = loaded.staff[index];

            return _StaffCard(
              staff: staff,
              onTap: () async {
                final changed = await context.push<bool>('/staff/${staff.id}');

                if (changed == true && mounted) {
                  await ref
                      .read(staffListControllerProvider.notifier)
                      .refresh();
                }
              },
            );
          },
        ),
      ),
    );
  }
}

class _StaffCard extends StatelessWidget {
  const _StaffCard({required this.staff, required this.onTap});

  final StaffMember staff;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primaryBranch = staff.primaryBranch;

    return Card(
      child: RecordTile(
        onTap: onTap,
        leading: const CircleAvatar(child: Icon(Icons.badge_outlined)),
        title: staff.name,
        subtitle: [
          staff.email,
          if (primaryBranch != null)
            '${primaryBranch.name} · ${primaryBranch.code}',
        ].join('\n'),
        trailing: const Icon(Icons.chevron_right),
        details: Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            Text(
              _roleLabel(context, staff.primaryRole),
              style: Theme.of(context).textTheme.labelLarge,
            ),
            ActivationBadge(active: staff.isActive),
          ],
        ),
      ),
    );
  }

  String _roleLabel(BuildContext context, String role) {
    switch (role) {
      case 'kitchen_staff':
        return context.tr('Kitchen Staff');
      case 'admin':
        return context.tr('Admin');
      case 'manager':
        return context.tr('Manager');
      case 'cashier':
        return context.tr('Cashier');
      default:
        return role.isEmpty ? context.tr('No role') : role;
    }
  }
}
