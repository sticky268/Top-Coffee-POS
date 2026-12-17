import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:top_coffee_pos/core/widgets/page_app_bar.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/page_content.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/subscription/subscription_action_guard.dart';
import '../../../core/widgets/app_buttons.dart' as pos_ui;
import '../../auth/application/auth_controller.dart';
import '../../auth/application/auth_state.dart';
import '../../auth/domain/auth_models.dart';
import '../data/staff_repository.dart';

class AddStaffScreen extends ConsumerStatefulWidget {
  const AddStaffScreen({super.key});

  @override
  ConsumerState<AddStaffScreen> createState() => _AddStaffScreenState();
}

class _AddStaffScreenState extends ConsumerState<AddStaffScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _selectedRole;
  final Set<int> _selectedBranchIds = <int>{};
  int? _primaryBranchId;
  bool _isActive = true;
  bool _isSaving = false;
  String? _errorMessage;

  static const _roles = <String>[
    'admin',
    'manager',
    'cashier',
    'kitchen_staff',
  ];

  List<String> _availableRoles() {
    final authState = ref.read(authControllerProvider);

    if (authState is AuthAuthenticated && authState.user.hasRole('admin')) {
      return _roles;
    }

    return const ['cashier', 'kitchen_staff'];
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  List<BranchSummary> _availableBranches() {
    final authState = ref.read(authControllerProvider);

    if (authState is AuthAuthenticated) {
      return authState.user.branches;
    }

    return const [];
  }

  Future<void> _createStaff() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedRole == null) {
      setState(() {
        _errorMessage = 'Please select a role.';
      });
      return;
    }

    if (_selectedBranchIds.isEmpty) {
      setState(() {
        _errorMessage = 'Please assign at least one branch.';
      });
      return;
    }

    if (_primaryBranchId == null ||
        !_selectedBranchIds.contains(_primaryBranchId)) {
      setState(() {
        _errorMessage = 'Please select a primary branch.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await ref.read(staffRepositoryProvider).createStaff(
            name: _nameController.text.trim(),
            email: _emailController.text.trim(),
            phone: _phoneController.text.trim().isEmpty
                ? null
                : _phoneController.text.trim(),
            password: _passwordController.text,
            role: _selectedRole!,
            branchIds: _selectedBranchIds.toList(),
            primaryBranchId: _primaryBranchId!,
            isActive: _isActive,
          );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('Staff member created successfully.'))),
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
        _errorMessage = _messageFor(e);
      });
    }
  }

  String _messageFor(Object error) {
    final message = error.toString();

    if (message.startsWith('Exception: ')) {
      return message.substring('Exception: '.length);
    }

    return message;
  }

  String? _requiredValidator(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required.';
    }

    return null;
  }

  String? _emailValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required.';
    }

    final email = value.trim();
    final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

    if (!emailPattern.hasMatch(email)) {
      return 'Enter a valid email address.';
    }

    return null;
  }

  String? _passwordValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required.';
    }

    if (value.length < 8) {
      return 'Password must be at least 8 characters.';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final branches = _availableBranches();
    final canModify = SubscriptionActionGuard.canModify(ref);

    return Scaffold(
      appBar: PageAppBar(title: Text(context.tr('Add Staff'))),
      body: PageContent(
        form: true,
        maxWidth: 800,
        child: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              children: [
                Text(
                  context.tr('Create staff account'),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr(
                      'Add a staff member and assign their role and branches.'),
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                _SectionCard(
                  title: context.tr('Personal information'),
                  children: [
                    TextFormField(
                      controller: _nameController,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: context.tr('Full name'),
                        hintText: context.tr('Enter full name'),
                      ),
                      validator: (value) =>
                          _requiredValidator(value, 'Full name'),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: context.tr('Email'),
                        hintText: 'staff@example.com',
                      ),
                      validator: _emailValidator,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: context.tr('Phone'),
                        hintText: context.tr('Optional'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  title: context.tr('Account'),
                  children: [
                    TextFormField(
                      controller: _passwordController,
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: context.tr('Password'),
                        hintText: context.tr('At least 8 characters'),
                      ),
                      validator: _passwordValidator,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _selectedRole,
                      decoration:
                          InputDecoration(labelText: context.tr('Role')),
                      items: _availableRoles()
                          .map(
                            (role) => DropdownMenuItem<String>(
                              value: role,
                              child: Text(context.tr(_roleLabel(role))),
                            ),
                          )
                          .toList(),
                      onChanged: _isSaving
                          ? null
                          : (value) {
                              setState(() {
                                _selectedRole = value;
                              });
                            },
                      validator: (value) =>
                          value == null ? 'Role is required.' : null,
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.tr('Active account')),
                      subtitle: Text(
                        context
                            .tr('Allow this staff member to use the system.'),
                      ),
                      value: _isActive,
                      onChanged: _isSaving
                          ? null
                          : (value) {
                              setState(() {
                                _isActive = value;
                              });
                            },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  title: context.tr('Branch access'),
                  children: [
                    if (branches.isEmpty)
                      Text(
                        context.tr('No accessible branches are available.'),
                        style: theme.textTheme.bodyMedium,
                      )
                    else
                      ...branches.map(
                        (branch) => CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(branch.name),
                          subtitle: Text(branch.code),
                          value: _selectedBranchIds.contains(branch.id),
                          onChanged: _isSaving
                              ? null
                              : (selected) {
                                  setState(() {
                                    if (selected == true) {
                                      _selectedBranchIds.add(branch.id);
                                    } else {
                                      _selectedBranchIds.remove(branch.id);

                                      if (_primaryBranchId == branch.id) {
                                        _primaryBranchId = null;
                                      }
                                    }
                                  });
                                },
                        ),
                      ),
                    if (_selectedBranchIds.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        isExpanded: true,
                        initialValue:
                            _selectedBranchIds.contains(_primaryBranchId)
                                ? _primaryBranchId
                                : null,
                        decoration: InputDecoration(
                          labelText: context.tr('Primary branch'),
                        ),
                        items: branches
                            .where(
                              (branch) =>
                                  _selectedBranchIds.contains(branch.id),
                            )
                            .map(
                              (branch) => DropdownMenuItem<int>(
                                value: branch.id,
                                child: Text('${branch.name} (${branch.code})'),
                              ),
                            )
                            .toList(),
                        onChanged: _isSaving
                            ? null
                            : (value) {
                                setState(() {
                                  _primaryBranchId = value;
                                });
                              },
                        validator: (value) => value == null
                            ? 'Primary branch is required.'
                            : null,
                      ),
                    ],
                  ],
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: theme.colorScheme.errorContainer,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: theme.colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.tr(_errorMessage!),
                            style: TextStyle(
                              color: theme.colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  height: 52,
                  child: pos_ui.PrimaryButton(
                    onPressed: _isSaving || !canModify ? null : _createStaff,
                    isLoading: _isSaving,
                    child: Text(context.tr('Create Staff')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'kitchen_staff':
        return 'Kitchen Staff';
      case 'cashier':
        return 'Cashier';
      case 'manager':
        return 'Manager';
      case 'admin':
        return 'Admin';
      default:
        return role;
    }
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}
