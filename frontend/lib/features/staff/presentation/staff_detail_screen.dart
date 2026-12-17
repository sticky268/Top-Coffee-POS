import '../../../core/widgets/activation_badge.dart';
import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:top_coffee_pos/core/widgets/page_app_bar.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/page_content.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/subscription/subscription_action_guard.dart';
import '../../../core/widgets/app_buttons.dart' as pos_ui;
import '../data/staff_repository.dart';
import '../domain/staff_models.dart';
import 'edit_staff_screen.dart';

class StaffDetailScreen extends ConsumerStatefulWidget {
  const StaffDetailScreen({super.key, required this.staffId});

  final int staffId;

  @override
  ConsumerState<StaffDetailScreen> createState() => _StaffDetailScreenState();
}

class _StaffDetailScreenState extends ConsumerState<StaffDetailScreen> {
  late Future<StaffMember> _staffFuture;

  @override
  void initState() {
    super.initState();
    _loadStaff();
  }

  void _loadStaff() {
    _staffFuture =
        ref.read(staffRepositoryProvider).getStaffMember(widget.staffId);
  }

  @override
  Widget build(BuildContext context) {
    final canModify = SubscriptionActionGuard.canModify(ref);
    return Scaffold(
      appBar: PageAppBar(
        title: Text(context.tr('Staff Profile')),
        actions: [
          pos_ui.IconButton(
            tooltip: canModify
                ? context.tr('Edit staff')
                : context.tr('Subscription is read-only'),
            icon: const Icon(Icons.edit_outlined),
            onPressed: canModify
                ? () async {
                    final changed = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) =>
                            EditStaffScreen(staffId: widget.staffId),
                      ),
                    );

                    if (changed == true && mounted) {
                      setState(_loadStaff);
                    }
                  }
                : null,
          ),
        ],
      ),
      body: PageContent(
        maxWidth: 800,
        child: FutureBuilder<StaffMember>(
          future: _staffFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    context.tr(snapshot.error.toString()),
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            final staff = snapshot.data;

            if (staff == null) {
              return Center(child: Text(context.tr('Staff member not found')));
            }

            return _StaffProfile(staff: staff);
          },
        ),
      ),
    );
  }
}

class _StaffProfile extends StatelessWidget {
  const _StaffProfile({required this.staff});

  final StaffMember staff;

  @override
  Widget build(BuildContext context) {
    final primaryBranch = staff.primaryBranch;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Center(
          child: CircleAvatar(
            radius: 36,
            child: Text(
              staff.name.isEmpty
                  ? '?'
                  : staff.name.substring(0, 1).toUpperCase(),
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            staff.name,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            _roleLabel(context, staff.primaryRole),
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _InfoRow(label: context.tr('Email'), value: staff.email),
                if (staff.phone != null && staff.phone!.isNotEmpty)
                  _InfoRow(label: context.tr('Phone'), value: staff.phone!),
                Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(context.tr('Status')),
                      ActivationBadge(active: staff.isActive)
                    ]),
                if (primaryBranch != null)
                  _InfoRow(
                    label: context.tr('Primary Branch'),
                    value: '${primaryBranch.name} · ${primaryBranch.code}',
                  ),
              ],
            ),
          ),
        ),
        if (staff.branches.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text(
            context.tr('Branches'),
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (final branch in staff.branches)
                  ListTile(
                    title: Text(branch.name),
                    subtitle: Text(branch.code),
                    trailing: branch.isPrimary
                        ? Chip(label: Text(context.tr('Primary')))
                        : null,
                  ),
              ],
            ),
          ),
        ],
      ],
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return DetailValue(label: label, value: value);
  }
}
