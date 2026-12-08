import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../models/finlab_models.dart';
import '../../services/api_client.dart';
import '../../services/session_controller.dart';
import '../../theme/finlab_theme.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/finlab_ui.dart';

/// Budgets tab backed by `/api/budgets` matching FinLab web's BudgetsView.
class BudgetsTab extends StatefulWidget {
  const BudgetsTab({super.key});

  @override
  State<BudgetsTab> createState() => BudgetsTabState();
}

class BudgetsTabState extends State<BudgetsTab> {
  List<BudgetModel> _budgets = const [];
  String _typeFilter = 'all';
  String? _error;
  bool _loading = true;
  bool _loadedOnce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadedOnce) {
      _loadedOnce = true;
      reload();
    }
  }

  Future<void> reload({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = _budgets.isEmpty;
        _error = null;
      });
    }
    try {
      final list = await FinLabScope.of(context).finance.getBudgets();
      if (!mounted) return;
      setState(() {
        _budgets = list;
        _loading = false;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load budgets.';
        _loading = false;
      });
    }
  }

  Future<void> _deleteBudget(BudgetModel budget) async {
    final confirmed = await confirmDeleteDialog(
      context,
      title: 'Delete Budget',
      message:
          'Delete "${budget.name}"? Your recorded transactions will not be affected.',
    );
    if (!confirmed || !mounted) return;
    try {
      await FinLabScope.of(context).finance.deleteBudget(budget.id);
      await reload();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _openBudgetForm({BudgetModel? existing}) async {
    final session = FinLabScope.of(context);
    final isEditing = existing != null;

    List<CategoryModel> categories = const [];
    List<AccountModel> accounts = const [];
    try {
      categories = await session.finance.getCategories(type: 'expense');
      accounts = await session.finance.getAccounts();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }

    if (!mounted) return;
    final defaultCurrency = accounts.isNotEmpty
        ? accounts.first.currency
        : (session.user?.baseCurrency ?? 'INR');

    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final amountCtrl = TextEditingController(
      text: existing != null ? existing.amount.toString() : '',
    );
    var budgetType = existing?.type ?? 'overall';
    CategoryModel? selectedCategory = categories
            .where((c) => c.id == existing?.categoryId)
            .firstOrNull ??
        categories.firstOrNull;
    var currency = existing?.currency ?? defaultCurrency;
    var period = existing?.period ?? 'monthly';
    var rolloverEnabled = existing?.rolloverEnabled ?? false;
    var isActive = existing?.isActive ?? true;
    DateTime? startDate = existing?.startDate;
    DateTime? endDate = existing?.endDate;
    String? formError;
    var saving = false;

    final saved = await showFinLabSheet<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isEditing ? 'Edit Budget' : 'Create Budget',
              style: FinLabText.bold20.copyWith(color: FinLabColors.textPrimary),
            ),
            const SizedBox(height: 16),
            AuthField(
              label: 'Budget Name',
              hint: 'e.g. Monthly Groceries, Total Monthly Spend',
              icon: Iconsax.chart_2,
              controller: nameCtrl,
            ),
            const SizedBox(height: 14),
            AuthField(
              label: 'Limit Amount ($currency)',
              hint: '0.00',
              icon: Iconsax.dollar_circle,
              controller: amountCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Text('Overall'),
                    selected: budgetType == 'overall',
                    selectedColor: FinLabColors.primarySoft,
                    onSelected: (_) =>
                        setSheetState(() => budgetType = 'overall'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: const Text('Category'),
                    selected: budgetType == 'category',
                    selectedColor: FinLabColors.primarySoft,
                    onSelected: categories.isEmpty
                        ? null
                        : (_) => setSheetState(() => budgetType = 'category'),
                  ),
                ),
              ],
            ),
            if (budgetType == 'category' && categories.isNotEmpty) ...[
              const SizedBox(height: 14),
              DropdownButtonFormField<CategoryModel>(
                value: selectedCategory ?? categories.first,
                decoration: finLabDropdownDecoration('Expense Category'),
                items: categories
                    .map(
                      (c) => DropdownMenuItem(value: c, child: Text(c.name)),
                    )
                    .toList(),
                onChanged: (v) => setSheetState(() => selectedCategory = v),
              ),
            ],
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: const ['daily', 'weekly', 'monthly', 'custom']
                      .contains(period)
                  ? period
                  : 'monthly',
              decoration: finLabDropdownDecoration('Period'),
              items: const [
                DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                DropdownMenuItem(value: 'daily', child: Text('Daily')),
                DropdownMenuItem(value: 'custom', child: Text('Custom Dates')),
              ],
              onChanged: (v) {
                if (v != null) setSheetState(() => period = v);
              },
            ),
            if (!isEditing) ...[
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: const ['INR', 'USD', 'EUR', 'GBP'].contains(currency)
                    ? currency
                    : 'INR',
                decoration: finLabDropdownDecoration('Currency'),
                items: const [
                  DropdownMenuItem(value: 'INR', child: Text('INR (₹)')),
                  DropdownMenuItem(value: 'USD', child: Text(r'USD ($)')),
                  DropdownMenuItem(value: 'EUR', child: Text('EUR (€)')),
                  DropdownMenuItem(value: 'GBP', child: Text('GBP (£)')),
                ],
                onChanged: (v) {
                  if (v != null) setSheetState(() => currency = v);
                },
              ),
            ],
            if (!isEditing && period == 'custom') ...[
              const SizedBox(height: 14),
              FinLabDateField(
                label: 'Start Date',
                value: startDate,
                onPick: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: startDate ?? DateTime.now(),
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setSheetState(() => startDate = picked);
                },
              ),
              const SizedBox(height: 14),
              FinLabDateField(
                label: 'End Date',
                value: endDate,
                onPick: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: endDate ?? (startDate ?? DateTime.now()),
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setSheetState(() => endDate = picked);
                },
              ),
            ],
            const SizedBox(height: 10),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeColor: FinLabColors.primary,
              title: Text(
                'Carry Unused Balance Forward',
                style: FinLabText.semiBold13.copyWith(
                  color: FinLabColors.textPrimary,
                ),
              ),
              value: rolloverEnabled,
              onChanged: (v) => setSheetState(() => rolloverEnabled = v),
            ),
            if (isEditing)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: FinLabColors.primary,
                title: Text(
                  'Budget Active',
                  style: FinLabText.semiBold13.copyWith(
                    color: FinLabColors.textPrimary,
                  ),
                ),
                value: isActive,
                onChanged: (v) => setSheetState(() => isActive = v),
              ),
            if (formError != null) ...[
              const SizedBox(height: 10),
              AuthStatusBanner(message: formError!, isError: true),
            ],
            const SizedBox(height: 18),
            PrimaryButton(
              label: isEditing ? 'Update Budget' : 'Save Budget',
              isLoading: saving,
              onPressed: () async {
                final amount = double.tryParse(amountCtrl.text.trim());
                if (nameCtrl.text.trim().isEmpty ||
                    amount == null ||
                    amount <= 0) {
                  setSheetState(
                    () => formError = 'Enter a budget name and positive amount.',
                  );
                  return;
                }
                if (!isEditing &&
                    period == 'custom' &&
                    (startDate == null || endDate == null)) {
                  setSheetState(
                    () => formError =
                        'Select start and end dates for custom period.',
                  );
                  return;
                }
                setSheetState(() {
                  saving = true;
                  formError = null;
                });
                try {
                  if (isEditing) {
                    await session.finance.updateBudget(
                      id: existing.id,
                      name: nameCtrl.text,
                      type: budgetType,
                      categoryId: selectedCategory?.id,
                      amount: amount,
                      period: period,
                      rolloverEnabled: rolloverEnabled,
                      isActive: isActive,
                    );
                  } else {
                    await session.finance.createBudget(
                      name: nameCtrl.text,
                      type: budgetType,
                      categoryId: selectedCategory?.id,
                      amount: amount,
                      currency: currency,
                      period: period,
                      startDate: startDate,
                      endDate: endDate,
                      rolloverEnabled: rolloverEnabled,
                    );
                  }
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } on ApiException catch (e) {
                  setSheetState(() {
                    saving = false;
                    formError = e.message;
                  });
                }
              },
            ),
          ],
        ),
      ),
    );

    nameCtrl.dispose();
    amountCtrl.dispose();

    if (saved == true) {
      await reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final filtered = _budgets.where((b) {
      if (_typeFilter == 'overall') return b.type == 'overall';
      if (_typeFilter == 'category') return b.type == 'category';
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: false,
      floatingActionButton: keyboardOpen
          ? null
          : Padding(
              padding: const EdgeInsets.only(bottom: 84),
              child: FloatingActionButton(
                heroTag: 'fab_budgets',
                backgroundColor: FinLabColors.primary,
                foregroundColor: FinLabColors.white,
                onPressed: () => _openBudgetForm(),
                child: const Icon(Iconsax.add),
              ),
            ),
      body: RefreshIndicator(
        color: FinLabColors.primary,
        onRefresh: reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
          children: [
            Text(
              'Budgets',
              style: FinLabText.bold24.copyWith(color: FinLabColors.textPrimary),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final entry in const [
                    ('all', 'All Budgets'),
                    ('overall', 'Overall'),
                    ('category', 'Category'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(entry.$2),
                        selected: _typeFilter == entry.$1,
                        selectedColor: FinLabColors.primarySoft,
                        labelStyle: FinLabText.semiBold12.copyWith(
                          color: _typeFilter == entry.$1
                              ? FinLabColors.primary
                              : FinLabColors.textSecondary,
                        ),
                        onSelected: (_) =>
                            setState(() => _typeFilter = entry.$1),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: Center(
                  child: CircularProgressIndicator(color: FinLabColors.primary),
                ),
              )
            else if (_error != null)
              FinLabErrorCard(message: _error!, onRetry: reload)
            else if (filtered.isEmpty)
              FinLabEmptyState(
                icon: Iconsax.chart_2,
                title: 'No budgets configured',
                subtitle: 'Set monthly spending limits to stay on track.',
                actionLabel: 'Create Budget',
                onAction: () => _openBudgetForm(),
              )
            else
              for (final b in filtered) ...[
                _BudgetCard(
                  budget: b,
                  onEdit: () => _openBudgetForm(existing: b),
                  onDelete: () => _deleteBudget(b),
                ),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.budget,
    required this.onEdit,
    required this.onDelete,
  });

  final BudgetModel budget;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final pct = budget.amount > 0 && budget.percentUsed == 0 && budget.spent > 0
        ? ((budget.spent / budget.amount) * 100).round()
        : budget.percentUsed;
    final progress = (pct / 100).clamp(0.0, 1.0);
    final isOver = budget.isOverspent || budget.spent > budget.amount;
    final barColor = isOver
        ? FinLabColors.red
        : (pct >= 75 ? FinLabColors.warning : FinLabColors.green);

    return FinLabCard(
      onTap: onEdit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      budget.name.isNotEmpty
                          ? budget.name
                          : (budget.categoryName.isNotEmpty
                              ? budget.categoryName
                              : 'Overall Budget'),
                      style: FinLabText.bold15.copyWith(
                        color: FinLabColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        budget.period.toUpperCase(),
                        budget.type == 'category'
                            ? (budget.categoryName.isNotEmpty
                                ? budget.categoryName
                                : 'Category')
                            : 'Overall Spending',
                        if (!budget.isActive) 'PAUSED',
                      ].join(' • '),
                      style: FinLabText.regular12.copyWith(
                        color: FinLabColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onEdit,
                tooltip: 'Edit',
                icon: const Icon(
                  Iconsax.edit_2,
                  size: 18,
                  color: FinLabColors.primary,
                ),
              ),
              IconButton(
                onPressed: onDelete,
                tooltip: 'Delete',
                icon: const Icon(
                  Iconsax.trash,
                  size: 18,
                  color: FinLabColors.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '$pct% spent',
                style: FinLabText.semiBold12.copyWith(
                  color: FinLabColors.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                isOver
                    ? 'Over budget!'
                    : '${formatMoney(budget.remaining, budget.currency)} left',
                style: FinLabText.semiBold12.copyWith(
                  color: isOver ? FinLabColors.red : FinLabColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: FinLabColors.surfaceRaised,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: 12),
          const Divider(color: FinLabColors.border, height: 1),
          const SizedBox(height: 10),
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Spent',
                    style: FinLabText.regular11.copyWith(
                      color: FinLabColors.textTertiary,
                    ),
                  ),
                  Text(
                    formatMoney(budget.spent, budget.currency),
                    style: FinLabText.bold14.copyWith(
                      color: FinLabColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Limit',
                    style: FinLabText.regular11.copyWith(
                      color: FinLabColors.textTertiary,
                    ),
                  ),
                  Text(
                    formatMoney(budget.amount, budget.currency),
                    style: FinLabText.bold14.copyWith(
                      color: FinLabColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
