import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../models/finlab_models.dart';
import '../../services/api_client.dart';
import '../../services/session_controller.dart';
import '../../theme/finlab_theme.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/finlab_ui.dart';

/// Recurring transactions manager with Schedules (create/edit/delete) and Occurrences (pending/upcoming/post).
class RecurringView extends StatefulWidget {
  const RecurringView({super.key});

  @override
  State<RecurringView> createState() => _RecurringViewState();
}

class _RecurringViewState extends State<RecurringView> {
  List<RecurringModel> _schedules = const [];
  List<RecurringOccurrenceModel> _occurrences = const [];
  bool _showOccurrences = true;
  String _occurrenceFilter = 'pending';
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
      final finance = FinLabScope.of(context).finance;
      final schedules = await finance.getRecurringTransactions();
      final occurrences = await finance.getRecurringOccurrences(
        status: _occurrenceFilter,
      );
      if (!mounted) return;
      setState(() {
        _schedules = schedules;
        _occurrences = occurrences;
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
        _error = 'Unable to load recurring transactions.';
        _loading = false;
      });
    }
  }

  Future<void> _postOccurrence(RecurringOccurrenceModel occ) async {
    try {
      await FinLabScope.of(context).finance.postRecurringOccurrence(occ.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Occurrence posted to transactions.')),
      );
      await _reload();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _deleteRecurring(RecurringModel schedule) async {
    final confirmed = await confirmDeleteDialog(
      context,
      title: 'Cancel Recurring Schedule',
      message:
          'Cancel "${schedule.description}" and skip unposted occurrences? Posted transactions remain in history.',
      confirmLabel: 'Cancel Schedule',
    );
    if (!confirmed || !mounted) return;
    try {
      await FinLabScope.of(context)
          .finance
          .deleteRecurringTransaction(schedule.id);
      await _reload();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _openRecurringForm({RecurringModel? existing}) async {
    final finance = FinLabScope.of(context).finance;
    List<AccountModel> accounts = const [];
    List<CategoryModel> categories = const [];
    try {
      accounts = await finance.getAccounts();
      categories = await finance.getCategories();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }

    if (!mounted) return;
    if (accounts.isEmpty || categories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please ensure at least one account and category exist.'),
        ),
      );
      return;
    }

    final isEditing = existing != null;
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final amountCtrl = TextEditingController(
      text: existing != null ? existing.amount.toString() : '',
    );
    final intervalCtrl = TextEditingController(
      text: (existing?.interval ?? 1).toString(),
    );
    final reminderDaysCtrl = TextEditingController(
      text: (existing?.reminderBeforeDays ?? 1).toString(),
    );

    var txType = existing?.type ?? 'expense';
    var frequency = existing?.frequency ?? 'monthly';
    var selectedAccount = accounts.firstWhere(
      (a) => a.id == existing?.accountId,
      orElse: () => accounts.first,
    );
    CategoryModel? selectedCategory = categories
            .where((c) => c.id == existing?.categoryId)
            .firstOrNull ??
        categories.where((c) => c.type == txType).firstOrNull ??
        categories.first;
    var startDate = existing?.startDate ?? DateTime.now();
    DateTime? endDate = existing?.endDate;
    var reminderEnabled = existing?.reminderEnabled ?? true;
    var autoPostEnabled = existing?.autoPostEnabled ?? false;
    String? formError;
    var saving = false;

    final saved = await showFinLabSheet<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final filteredCats =
              categories.where((c) => c.type == txType).toList();
          if (filteredCats.isNotEmpty &&
              (selectedCategory == null ||
                  !filteredCats.any((c) => c.id == selectedCategory!.id))) {
            selectedCategory = filteredCats.first;
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEditing ? 'Edit Recurring Schedule' : 'New Recurring Schedule',
                style: FinLabText.bold20.copyWith(
                  color: FinLabColors.textPrimary,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  for (final t in ['expense', 'income'])
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: t == 'expense' ? 8 : 0),
                        child: ChoiceChip(
                          label: Text(t == 'expense' ? 'Expense' : 'Income'),
                          selected: txType == t,
                          selectedColor: FinLabColors.primarySoft,
                          onSelected: (_) => setSheetState(() => txType = t),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              AuthField(
                label: 'Description',
                hint: 'Rent, Netflix, Monthly Salary...',
                icon: Iconsax.repeat,
                controller: descCtrl,
              ),
              const SizedBox(height: 14),
              AuthField(
                label: 'Amount (${selectedAccount.currency})',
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
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      value: const [
                        'daily',
                        'weekly',
                        'monthly',
                        'yearly',
                        'custom',
                      ].contains(frequency)
                          ? frequency
                          : 'monthly',
                      decoration: finLabDropdownDecoration('Frequency'),
                      items: const [
                        DropdownMenuItem(value: 'daily', child: Text('Daily')),
                        DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                        DropdownMenuItem(
                            value: 'monthly', child: Text('Monthly')),
                        DropdownMenuItem(value: 'yearly', child: Text('Yearly')),
                        DropdownMenuItem(value: 'custom', child: Text('Custom')),
                      ],
                      onChanged: (v) {
                        if (v != null) setSheetState(() => frequency = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AuthField(
                      label: 'Interval',
                      hint: '1',
                      icon: Iconsax.calendar,
                      controller: intervalCtrl,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<AccountModel>(
                value: selectedAccount,
                decoration: finLabDropdownDecoration('Account'),
                items: accounts
                    .map(
                      (a) => DropdownMenuItem(
                        value: a,
                        child: Text('${a.name} (${a.currency})'),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setSheetState(() => selectedAccount = v);
                },
              ),
              if (filteredCats.isNotEmpty) ...[
                const SizedBox(height: 14),
                DropdownButtonFormField<CategoryModel>(
                  value: selectedCategory ?? filteredCats.first,
                  decoration: finLabDropdownDecoration('Category'),
                  items: filteredCats
                      .map(
                        (c) => DropdownMenuItem(
                          value: c,
                          child: Text(c.name),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setSheetState(() => selectedCategory = v),
                ),
              ],
              const SizedBox(height: 14),
              FinLabDateField(
                label: 'Start Date',
                value: startDate,
                onPick: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: startDate,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setSheetState(() => startDate = picked);
                },
              ),
              const SizedBox(height: 14),
              FinLabDateField(
                label: 'End Date (optional)',
                value: endDate,
                onPick: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: endDate ?? startDate,
                    firstDate: startDate,
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setSheetState(() => endDate = picked);
                },
                onClear: () => setSheetState(() => endDate = null),
              ),
              const SizedBox(height: 10),
              if (!isEditing) ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: FinLabColors.primary,
                  title: Text(
                    'Enable Reminders',
                    style: FinLabText.semiBold13.copyWith(
                      color: FinLabColors.textPrimary,
                    ),
                  ),
                  value: reminderEnabled,
                  onChanged: (v) => setSheetState(() => reminderEnabled = v),
                ),
                if (reminderEnabled) ...[
                  AuthField(
                    label: 'Remind Before (Days)',
                    hint: '1',
                    icon: Iconsax.notification,
                    controller: reminderDaysCtrl,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 8),
                ],
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: FinLabColors.primary,
                title: Text(
                  'Auto-Post When Due',
                  style: FinLabText.semiBold13.copyWith(
                    color: FinLabColors.textPrimary,
                  ),
                ),
                value: autoPostEnabled,
                onChanged: (v) => setSheetState(() => autoPostEnabled = v),
              ),
              if (formError != null) ...[
                const SizedBox(height: 12),
                AuthStatusBanner(message: formError!, isError: true),
              ],
              const SizedBox(height: 18),
              PrimaryButton(
                label: isEditing ? 'Update Schedule' : 'Save Schedule',
                isLoading: saving,
                onPressed: () async {
                  final amt = double.tryParse(amountCtrl.text.trim());
                  final interval =
                      int.tryParse(intervalCtrl.text.trim()) ?? 1;
                  final remindDays =
                      int.tryParse(reminderDaysCtrl.text.trim()) ?? 1;
                  if (descCtrl.text.trim().isEmpty ||
                      amt == null ||
                      amt <= 0 ||
                      selectedCategory == null) {
                    setSheetState(
                      () => formError =
                          'Enter description, positive amount, and category.',
                    );
                    return;
                  }
                  setSheetState(() {
                    saving = true;
                    formError = null;
                  });
                  try {
                    if (isEditing) {
                      await finance.updateRecurringTransaction(
                        id: existing.id,
                        type: txType,
                        amount: amt,
                        currency: selectedAccount.currency,
                        accountId: selectedAccount.id,
                        categoryId: selectedCategory!.id,
                        description: descCtrl.text,
                        frequency: frequency,
                        interval: interval.clamp(1, 365),
                        startDate: startDate,
                        endDate: endDate,
                        clearEndDate: endDate == null,
                        autoPostEnabled: autoPostEnabled,
                      );
                    } else {
                      await finance.createRecurringTransaction(
                        type: txType,
                        amount: amt,
                        currency: selectedAccount.currency,
                        accountId: selectedAccount.id,
                        categoryId: selectedCategory!.id,
                        description: descCtrl.text,
                        frequency: frequency,
                        interval: interval.clamp(1, 365),
                        startDate: startDate,
                        endDate: endDate,
                        reminderEnabled: reminderEnabled,
                        reminderBeforeDays: remindDays.clamp(0, 30),
                        autoPostEnabled: autoPostEnabled,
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
    descCtrl.dispose();
    amountCtrl.dispose();
    intervalCtrl.dispose();
    reminderDaysCtrl.dispose();
    if (saved == true) await _reload();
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
              heroTag: 'fab_recurring',
              backgroundColor: FinLabColors.primary,
              foregroundColor: FinLabColors.white,
              onPressed: () => _openRecurringForm(),
              child: const Icon(Iconsax.add),
            ),
      body: SafeArea(
        child: Column(
          children: [
            const SubPageAppBar(title: 'Recurring Transactions'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Occurrences')),
                      selected: _showOccurrences,
                      selectedColor: FinLabColors.primarySoft,
                      onSelected: (_) =>
                          setState(() => _showOccurrences = true),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Schedules')),
                      selected: !_showOccurrences,
                      selectedColor: FinLabColors.primarySoft,
                      onSelected: (_) =>
                          setState(() => _showOccurrences = false),
                    ),
                  ),
                ],
              ),
            ),
            if (_showOccurrences) ...[
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    for (final entry in const [
                      ('pending', 'Pending'),
                      ('upcoming', 'Upcoming'),
                      ('posted', 'Posted'),
                      ('skipped', 'Skipped'),
                      ('all', 'All'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(entry.$2),
                          selected: _occurrenceFilter == entry.$1,
                          selectedColor: FinLabColors.primarySoft,
                          onSelected: (_) {
                            setState(() => _occurrenceFilter = entry.$1);
                            _reload();
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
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
                    else if (_showOccurrences)
                      if (_occurrences.isEmpty)
                        FinLabEmptyState(
                          icon: Iconsax.calendar,
                          title: 'No $_occurrenceFilter occurrences',
                          subtitle:
                              'Scheduled bills and recurring income appear here.',
                          actionLabel: 'Add Schedule',
                          onAction: () => _openRecurringForm(),
                        )
                      else
                        for (final occ in _occurrences) ...[
                          FinLabCard(
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: FinLabColors.primarySoft,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Iconsax.calendar,
                                    size: 18,
                                    color: FinLabColors.primary,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        occ.description,
                                        style: FinLabText.bold14.copyWith(
                                          color: FinLabColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        [
                                          occ.status.toUpperCase(),
                                          if (occ.dueDate != null)
                                            formatShortDate(occ.dueDate),
                                          if (occ.accountName.isNotEmpty)
                                            occ.accountName,
                                        ].join(' • '),
                                        style: FinLabText.regular12.copyWith(
                                          color: FinLabColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      formatMoney(occ.amount, occ.currency),
                                      style: FinLabText.bold14.copyWith(
                                        color: occ.type == 'income'
                                            ? FinLabColors.green
                                            : FinLabColors.red,
                                      ),
                                    ),
                                    if (occ.status == 'pending' ||
                                        occ.status == 'upcoming')
                                      TextButton(
                                        onPressed: () => _postOccurrence(occ),
                                        style: TextButton.styleFrom(
                                          foregroundColor: FinLabColors.primary,
                                          padding: EdgeInsets.zero,
                                          minimumSize: const Size(0, 28),
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        child: const Text('Post Now'),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                        ]
                    else if (_schedules.isEmpty)
                      FinLabEmptyState(
                        icon: Iconsax.repeat,
                        title: 'No recurring schedules',
                        subtitle:
                            'Automate subscriptions, rent, and recurring pay.',
                        actionLabel: 'Add Schedule',
                        onAction: () => _openRecurringForm(),
                      )
                    else
                      for (final r in _schedules) ...[
                        FinLabCard(
                          onTap: () => _openRecurringForm(existing: r),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: FinLabColors.primarySoft,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Iconsax.repeat,
                                  size: 18,
                                  color: FinLabColors.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      r.description,
                                      style: FinLabText.bold14.copyWith(
                                        color: FinLabColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${r.frequency.toUpperCase()} • ${r.categoryName.isNotEmpty ? r.categoryName : r.type}',
                                      style: FinLabText.regular12.copyWith(
                                        color: FinLabColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    formatMoney(r.amount, r.currency),
                                    style: FinLabText.bold14.copyWith(
                                      color: r.type == 'income'
                                          ? FinLabColors.green
                                          : FinLabColors.red,
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        onPressed: () =>
                                            _openRecurringForm(existing: r),
                                        visualDensity: VisualDensity.compact,
                                        tooltip: 'Edit',
                                        icon: const Icon(
                                          Iconsax.edit_2,
                                          size: 16,
                                          color: FinLabColors.primary,
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () => _deleteRecurring(r),
                                        visualDensity: VisualDensity.compact,
                                        tooltip: 'Cancel schedule',
                                        icon: const Icon(
                                          Iconsax.trash,
                                          size: 16,
                                          color: FinLabColors.red,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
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
