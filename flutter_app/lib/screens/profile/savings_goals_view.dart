import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../models/finlab_models.dart';
import '../../services/api_client.dart';
import '../../services/session_controller.dart';
import '../../theme/finlab_theme.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/finlab_ui.dart';

/// Savings goals manager with create, edit, pause/resume, deposit/withdrawal, history, and delete confirmation.
class SavingsGoalsView extends StatefulWidget {
  const SavingsGoalsView({super.key});

  @override
  State<SavingsGoalsView> createState() => _SavingsGoalsViewState();
}

class _SavingsGoalsViewState extends State<SavingsGoalsView> {
  List<SavingsGoalModel> _goals = const [];
  String? _error;
  bool _loading = true;
  bool _loadedOnce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadedOnce) {
      _loadedOnce = true;
      _reload();
    }
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await FinLabScope.of(context).finance.getSavingsGoals();
      if (!mounted) return;
      setState(() {
        _goals = list;
        _loading = false;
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
        _error = 'Unable to load savings goals.';
        _loading = false;
      });
    }
  }

  Future<void> _openGoalForm({SavingsGoalModel? existing}) async {
    final session = FinLabScope.of(context);
    final isEditing = existing != null;

    List<AccountModel> accounts = const [];
    try {
      accounts = await session.finance.getAccounts();
    } catch (_) {}

    if (!mounted) return;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final targetCtrl = TextEditingController(
      text: existing != null ? existing.targetAmount.toString() : '',
    );
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    var currency = existing?.currency ?? session.user?.baseCurrency ?? 'INR';
    String? linkedAccountId =
        existing?.linkedAccountId.isNotEmpty == true ? existing!.linkedAccountId : null;
    DateTime? targetDate = existing?.targetDate;
    String? formError;
    var saving = false;

    final saved = await showFinLabSheet<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final matchingAccounts =
              accounts.where((a) => a.currency == currency).toList();
          if (linkedAccountId != null &&
              !matchingAccounts.any((a) => a.id == linkedAccountId)) {
            linkedAccountId = null;
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEditing ? 'Edit Savings Goal' : 'New Savings Goal',
                style: FinLabText.bold20.copyWith(
                  color: FinLabColors.textPrimary,
                ),
              ),
              const SizedBox(height: 14),
              AuthField(
                label: 'Goal Name',
                hint: 'Emergency Fund, Vacation...',
                icon: Iconsax.coin_1,
                controller: nameCtrl,
              ),
              const SizedBox(height: 14),
              AuthField(
                label: 'Target Amount ($currency)',
                hint: '50000',
                icon: Iconsax.dollar_circle,
                controller: targetCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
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
              const SizedBox(height: 14),
              AuthField(
                label: 'Description (optional)',
                hint: '6 months living expenses...',
                icon: Iconsax.edit,
                controller: descCtrl,
              ),
              if (matchingAccounts.isNotEmpty) ...[
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: linkedAccountId ?? '',
                  decoration: finLabDropdownDecoration('Linked Account (optional)'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('None')),
                    ...matchingAccounts.map(
                      (a) => DropdownMenuItem(
                        value: a.id,
                        child: Text('${a.name} (${a.currency})'),
                      ),
                    ),
                  ],
                  onChanged: (v) => setSheetState(
                    () => linkedAccountId = (v == null || v.isEmpty) ? null : v,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              FinLabDateField(
                label: 'Target Date (optional)',
                value: targetDate,
                onPick: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate:
                        targetDate ?? DateTime.now().add(const Duration(days: 90)),
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setSheetState(() => targetDate = picked);
                },
                onClear: () => setSheetState(() => targetDate = null),
              ),
              if (formError != null) ...[
                const SizedBox(height: 12),
                AuthStatusBanner(message: formError!, isError: true),
              ],
              const SizedBox(height: 20),
              PrimaryButton(
                label: isEditing ? 'Update Goal' : 'Create Goal',
                isLoading: saving,
                onPressed: () async {
                  final target = double.tryParse(targetCtrl.text.trim());
                  if (nameCtrl.text.trim().isEmpty ||
                      target == null ||
                      target <= 0) {
                    setSheetState(
                      () => formError = 'Enter a goal name and positive target.',
                    );
                    return;
                  }
                  setSheetState(() {
                    saving = true;
                    formError = null;
                  });
                  try {
                    if (isEditing) {
                      await session.finance.updateSavingsGoal(
                        id: existing.id,
                        name: nameCtrl.text,
                        description: descCtrl.text,
                        targetAmount: target,
                        linkedAccountId: linkedAccountId ?? '',
                        targetDate: targetDate,
                        clearTargetDate: targetDate == null,
                      );
                    } else {
                      await session.finance.createSavingsGoal(
                        name: nameCtrl.text,
                        targetAmount: target,
                        currency: currency,
                        description: descCtrl.text,
                        linkedAccountId: linkedAccountId,
                        targetDate: targetDate,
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
          );
        },
      ),
    );
    nameCtrl.dispose();
    targetCtrl.dispose();
    descCtrl.dispose();
    if (saved == true) await _reload();
  }

  Future<void> _togglePause(SavingsGoalModel goal) async {
    final nextStatus = goal.status == 'paused' ? 'active' : 'paused';
    try {
      await FinLabScope.of(context).finance.updateSavingsGoal(
            id: goal.id,
            status: nextStatus,
          );
      await _reload();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _openContributionSheet(SavingsGoalModel goal) async {
    final amountCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    var type = 'deposit';
    var date = DateTime.now();
    String? formError;
    var saving = false;

    final added = await showFinLabSheet<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Update Savings • ${goal.name}',
              style: FinLabText.bold15.copyWith(color: FinLabColors.textPrimary),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final t in ['deposit', 'withdrawal'])
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: t == 'deposit' ? 8 : 0),
                      child: ChoiceChip(
                        label: Text(t == 'deposit' ? 'Deposit' : 'Withdraw'),
                        selected: type == t,
                        selectedColor: FinLabColors.primarySoft,
                        onSelected: (_) => setSheetState(() => type = t),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            AuthField(
              label: 'Amount (${goal.currency})',
              hint: '1000',
              icon: Iconsax.dollar_circle,
              controller: amountCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 14),
            FinLabDateField(
              label: 'Date',
              value: date,
              onPick: () async {
                final picked = await showDatePicker(
                  context: ctx,
                  initialDate: date,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (picked != null) setSheetState(() => date = picked);
              },
            ),
            const SizedBox(height: 14),
            AuthField(
              label: 'Notes (optional)',
              hint: 'Monthly bonus, partial transfer...',
              icon: Iconsax.edit,
              controller: notesCtrl,
            ),
            if (formError != null) ...[
              const SizedBox(height: 12),
              AuthStatusBanner(message: formError!, isError: true),
            ],
            const SizedBox(height: 20),
            PrimaryButton(
              label: type == 'deposit'
                  ? 'Record Contribution'
                  : 'Record Withdrawal',
              isLoading: saving,
              onPressed: () async {
                final amt = double.tryParse(amountCtrl.text.trim());
                if (amt == null || amt <= 0) {
                  setSheetState(
                    () => formError = 'Enter a valid positive amount.',
                  );
                  return;
                }
                setSheetState(() {
                  saving = true;
                  formError = null;
                });
                try {
                  await FinLabScope.of(context).finance.recordGoalContribution(
                        goalId: goal.id,
                        type: type,
                        amount: amt,
                        notes: notesCtrl.text,
                        date: date,
                      );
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
    amountCtrl.dispose();
    notesCtrl.dispose();
    if (added == true) await _reload();
  }

  Future<void> _openHistorySheet(SavingsGoalModel goal) async {
    List<SavingsContributionModel> history = const [];
    try {
      history = await FinLabScope.of(context).finance.getGoalHistory(goal.id);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }

    if (!mounted) return;
    await showFinLabSheet<void>(
      context: context,
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'History • ${goal.name}',
            style: FinLabText.bold20.copyWith(color: FinLabColors.textPrimary),
          ),
          const SizedBox(height: 14),
          if (history.isEmpty)
            Text(
              'No contributions recorded yet.',
              style: FinLabText.regular13.copyWith(
                color: FinLabColors.textSecondary,
              ),
            )
          else
            for (final h in history) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      h.type == 'withdrawal'
                          ? Iconsax.trend_down
                          : Iconsax.trend_up,
                      size: 18,
                      color: h.type == 'withdrawal'
                          ? FinLabColors.red
                          : FinLabColors.green,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            h.notes.isNotEmpty
                                ? h.notes
                                : (h.type == 'withdrawal'
                                    ? 'Withdrawal'
                                    : 'Deposit'),
                            style: FinLabText.semiBold13.copyWith(
                              color: FinLabColors.textPrimary,
                            ),
                          ),
                          if (h.date != null)
                            Text(
                              formatShortDate(h.date),
                              style: FinLabText.regular11.copyWith(
                                color: FinLabColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      '${h.type == 'withdrawal' ? '-' : '+'}${formatMoney(h.amount, goal.currency)}',
                      style: FinLabText.bold14.copyWith(
                        color: h.type == 'withdrawal'
                            ? FinLabColors.red
                            : FinLabColors.green,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: FinLabColors.border, height: 1),
            ],
        ],
      ),
    );
  }

  Future<void> _deleteGoal(SavingsGoalModel goal) async {
    final confirmed = await confirmDeleteDialog(
      context,
      title: 'Delete Savings Goal',
      message: 'Delete "${goal.name}" and its contribution history?',
    );
    if (!confirmed || !mounted) return;
    try {
      await FinLabScope.of(context).finance.deleteSavingsGoal(goal.id);
      await _reload();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      backgroundColor: FinLabColors.background,
      resizeToAvoidBottomInset: false,
      floatingActionButton: keyboardOpen
          ? null
          : FloatingActionButton(
              heroTag: 'fab_savings',
              backgroundColor: FinLabColors.primary,
              foregroundColor: FinLabColors.white,
              onPressed: () => _openGoalForm(),
              child: const Icon(Iconsax.add),
            ),
      body: SafeArea(
        child: Column(
          children: [
            const SubPageAppBar(title: 'Savings Goals'),
            Expanded(
              child: RefreshIndicator(
                color: FinLabColors.primary,
                onRefresh: _reload,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
                  children: [
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.only(top: 40),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: FinLabColors.primary,
                          ),
                        ),
                      )
                    else if (_error != null)
                      FinLabErrorCard(message: _error!, onRetry: _reload)
                    else if (_goals.isEmpty)
                      FinLabEmptyState(
                        icon: Iconsax.coin_1,
                        title: 'No savings goals yet',
                        subtitle: 'Create a target to start saving with clarity.',
                        actionLabel: 'Create Goal',
                        onAction: () => _openGoalForm(),
                      )
                    else
                      for (final g in _goals) ...[
                        FinLabCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                g.name,
                                                style: FinLabText.bold15.copyWith(
                                                  color:
                                                      FinLabColors.textPrimary,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: g.status == 'paused'
                                                    ? FinLabColors.surfaceRaised
                                                    : FinLabColors.primarySoft,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                g.status.toUpperCase(),
                                                style: FinLabText.bold(10)
                                                    .copyWith(
                                                  color: g.status == 'paused'
                                                      ? FinLabColors
                                                          .textSecondary
                                                      : FinLabColors.primary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (g.description.isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            g.description,
                                            style: FinLabText.regular12.copyWith(
                                              color: FinLabColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => _openGoalForm(existing: g),
                                    tooltip: 'Edit',
                                    icon: const Icon(
                                      Iconsax.edit_2,
                                      size: 17,
                                      color: FinLabColors.primary,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => _deleteGoal(g),
                                    tooltip: 'Delete',
                                    icon: const Icon(
                                      Iconsax.trash,
                                      size: 17,
                                      color: FinLabColors.red,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: (g.percentage / 100).clamp(0.0, 1.0),
                                  minHeight: 8,
                                  backgroundColor: FinLabColors.surfaceRaised,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    g.status == 'paused'
                                        ? FinLabColors.textTertiary
                                        : FinLabColors.green,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Text(
                                    '${formatMoney(g.currentAmount, g.currency)} (${g.percentage}%)',
                                    style: FinLabText.semiBold12.copyWith(
                                      color: FinLabColors.green,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    'Target ${formatMoney(g.targetAmount, g.currency)}',
                                    style: FinLabText.medium12.copyWith(
                                      color: FinLabColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 4,
                                children: [
                                  if (g.status != 'completed')
                                    TextButton.icon(
                                      onPressed: () => _togglePause(g),
                                      icon: Icon(
                                        g.status == 'paused'
                                            ? Icons.play_arrow_rounded
                                            : Icons.pause_rounded,
                                        size: 16,
                                      ),
                                      label: Text(
                                        g.status == 'paused'
                                            ? 'Resume'
                                            : 'Pause',
                                      ),
                                      style: TextButton.styleFrom(
                                        foregroundColor:
                                            FinLabColors.textSecondary,
                                      ),
                                    ),
                                  TextButton.icon(
                                    onPressed: () => _openHistorySheet(g),
                                    icon: const Icon(Iconsax.receipt_item,
                                        size: 15),
                                    label: const Text('History'),
                                    style: TextButton.styleFrom(
                                      foregroundColor: FinLabColors.primary,
                                    ),
                                  ),
                                  if (g.status != 'paused')
                                    TextButton.icon(
                                      onPressed: () =>
                                          _openContributionSheet(g),
                                      icon: const Icon(Iconsax.add, size: 16),
                                      label: const Text('Contribute'),
                                      style: TextButton.styleFrom(
                                        foregroundColor: FinLabColors.primary,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
