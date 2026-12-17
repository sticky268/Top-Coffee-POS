import 'package:top_coffee_pos/core/l10n/messages.dart';
import 'package:top_coffee_pos/core/widgets/page_app_bar.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/page_content.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_exceptions.dart';
import '../../../core/branch/current_branch_provider.dart';
import '../../../core/widgets/app_buttons.dart' as pos_ui;
import '../application/expense_categories_controller.dart';
import '../application/expense_categories_state.dart';
import '../data/expenses_repository.dart';
import '../domain/expense_models.dart';

class AddExpenseScreen extends ConsumerStatefulWidget {
  const AddExpenseScreen({super.key, this.expense});

  final Expense? expense;

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();

  int? _selectedCategoryId;
  DateTime _spentAt = DateTime.now();
  bool _isSaving = false;
  int? _branchId;

  @override
  void initState() {
    super.initState();
    _branchId = ref.read(currentBranchProvider)?.id;
    final expense = widget.expense;
    if (expense != null) {
      _selectedCategoryId = expense.expenseCategoryId;
      _amountController.text = expense.amount.toStringAsFixed(2);
      _descriptionController.text = expense.description ?? '';
      _spentAt = expense.spentAt.toLocal();
    }

    Future.microtask(
      () => ref.read(expenseCategoriesControllerProvider.notifier).load(),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _saveExpense() async {
    if (_isSaving) return;
    if (_branchId == null ||
        ref.read(currentBranchProvider)?.id != _branchId ||
        (widget.expense != null && widget.expense!.branchId != _branchId)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content:
            Text(context.tr('Branch changed. Reopen the expense form for this branch.')),
      ));
      return;
    }
    final categoryId = _selectedCategoryId;
    final amount = double.tryParse(_amountController.text.trim());

    if (categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('Please select an expense category.'))),
      );
      return;
    }

    if (amount == null || !amount.isFinite || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('Please enter a valid amount.'))),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final repository = ref.read(expensesRepositoryProvider);
      final description = _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim();
      final spentAt = DateFormat('yyyy-MM-dd').format(_spentAt);

      if (widget.expense == null) {
        await repository.createExpense(
          categoryId: categoryId,
          amount: amount,
          description: description,
          spentAt: spentAt,
        );
      } else {
        await repository.updateExpense(
          id: widget.expense!.id,
          categoryId: categoryId,
          amount: amount,
          description: description,
          spentAt: spentAt,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.expense == null
                ? context.tr('Expense created successfully.')
                : context.tr('Expense updated successfully.'),
          ),
        ),
      );

      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;

      final message = widget.expense == null &&
              (error is NetworkException || error is ServerException)
          ? '${error.message} Your request is saved. Retry the same details '
              'or check saved requests in Daily Operations.'
          : error.message;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.tr(message))));
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(
          SnackBar(content: Text(context.tr('Could not save expense.'))));
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _selectCategory(List<ExpenseCategory> categories) async {
    final selected = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return SimpleDialog(
          title: Text(context.tr('Select Category')),
          children: categories
              .map(
                (category) => SimpleDialogOption(
                  onPressed: () {
                    Navigator.of(dialogContext).pop(category.id);
                  },
                  child: Text(category.name),
                ),
              )
              .toList(),
        );
      },
    );

    if (selected != null && mounted) {
      setState(() {
        _selectedCategoryId = selected;
      });
    }
  }

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _spentAt,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (selected != null) {
      setState(() {
        _spentAt = selected;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoryState = ref.watch(expenseCategoriesControllerProvider);

    return Scaffold(
      appBar: PageAppBar(
        title: Text(context.tr(widget.expense == null ? 'Add Expense' : 'Edit Expense')),
      ),
      body: PageContent(
        form: true,
        maxWidth: 800,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              switch (categoryState) {
                ExpenseCategoriesLoading() => const LinearProgressIndicator(),
                ExpenseCategoriesError(:final message) => Text(
                    context.tr(message),
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ExpenseCategoriesLoaded(:final categories) =>
                  pos_ui.ActionSurface(
                    onTap: () => _selectCategory(categories),
                    borderRadius: BorderRadius.circular(4),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: context.tr('Category'),
                        border: const OutlineInputBorder(),
                      ),
                      child: Text(
                        _selectedCategoryId == null
                            ? context.tr('Select category')
                            : categories
                                .firstWhere(
                                  (category) =>
                                      category.id == _selectedCategoryId,
                                )
                                .name,
                      ),
                    ),
                  ),
              },
              const SizedBox(height: 16),
              TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: context.tr('Amount'),
                  prefixText: '\$ ',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _descriptionController,
                maxLength: 255,
                decoration: InputDecoration(
                  labelText: context.tr('Description'),
                  hintText: context.tr('What was this expense for?'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              pos_ui.ActionSurface(
                onTap: _selectDate,
                borderRadius: BorderRadius.circular(4),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: context.tr('Spent date'),
                    border: const OutlineInputBorder(),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined),
                      const SizedBox(width: 16),
                      Text(DateFormat('MMM d, yyyy').format(_spentAt)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              pos_ui.PrimaryButton.icon(
                onPressed: _isSaving ? null : _saveExpense,
                isLoading: _isSaving,
                icon: const Icon(Icons.save_outlined),
                label: Text(
                  _isSaving
                      ? context.tr('Saving...')
                      : (widget.expense == null
                          ? context.tr('Save Expense')
                          : context.tr('Update Expense')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
