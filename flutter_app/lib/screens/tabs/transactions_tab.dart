import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../models/finlab_models.dart';
import '../../services/api_client.dart';
import '../../services/session_controller.dart';
import '../../theme/finlab_theme.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/finlab_ui.dart';

/// Transactions tab backed by `/api/transactions` with create, edit, delete, and restore.
class TransactionsTab extends StatefulWidget {
  const TransactionsTab({super.key, this.onDataChanged});

  final VoidCallback? onDataChanged;

  @override
  State<TransactionsTab> createState() => TransactionsTabState();
}

class TransactionsTabState extends State<TransactionsTab> {
  final _searchController = TextEditingController();
  List<TransactionModel> _items = const [];
  String _filterType = 'all';
  bool _showTrash = false;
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await FinLabScope.of(context).finance.getTransactions(
            type: _filterType,
            search: _searchController.text,
            isDeleted: _showTrash,
          );
      if (!mounted) return;
      setState(() {
        _items = list;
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
        _error = 'Unable to load transactions.';
        _loading = false;
      });
    }
  }

  Future<void> _deleteTx(TransactionModel tx) async {
    final confirmed = await confirmDeleteDialog(
      context,
      title: 'Delete Transaction',
      message:
          'Move "${tx.description.isNotEmpty ? tx.description : tx.type}" (${formatMoney(tx.amount, tx.currency)}) to Trash and reverse its balance impact?',
    );
    if (!confirmed || !mounted) return;
    try {
      await FinLabScope.of(context).finance.deleteTransaction(tx.id);
      widget.onDataChanged?.call();
      await reload();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _restoreTx(TransactionModel tx) async {
    try {
      await FinLabScope.of(context).finance.restoreTransaction(tx.id);
      widget.onDataChanged?.call();
      await reload();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _openTransactionForm({TransactionModel? existing}) async {
    final finance = FinLabScope.of(context).finance;
    List<AccountModel> accounts = const [];
    List<CategoryModel> categories = const [];
    List<TransactionModel> expenses = const [];
    try {
      accounts = await finance.getAccounts();
      categories = await finance.getCategories();
      if (existing == null) {
        expenses = await finance.getTransactions(type: 'expense', limit: 30);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
      return;
    }

    if (!mounted) return;
    if (accounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Create an account first in the Account tab.'),
        ),
      );
      return;
    }

    final isEditing = existing != null;
    var txType = existing?.type ?? 'expense';
    var selectedAccount = accounts.firstWhere(
      (a) => a.id == existing?.accountId,
      orElse: () => accounts.first,
    );
    AccountModel? destAccount = accounts.where((a) => a.id != selectedAccount.id).firstOrNull;
    if (existing != null && existing.destinationAccountId.isNotEmpty) {
      destAccount = accounts
          .where((a) => a.id == existing.destinationAccountId)
          .firstOrNull;
    }
    CategoryModel? selectedCategory = categories
        .where((c) => c.id == existing?.categoryId)
        .firstOrNull ??
        categories.where((c) => c.type == txType).firstOrNull;
    TransactionModel? originalExpense = expenses.firstOrNull;

    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final amountCtrl = TextEditingController(
      text: existing != null ? existing.amount.toString() : '',
    );
    final destAmountCtrl = TextEditingController(
      text: existing?.destinationAmount != null
          ? existing!.destinationAmount.toString()
          : '',
    );
    var txDate = existing?.transactionDate ?? DateTime.now();
    String? formError;
    var saving = false;

    final saved = await showFinLabSheet<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final filteredCats =
              categories.where((c) => c.type == txType).toList();
          if ((txType == 'expense' || txType == 'income') &&
              filteredCats.isNotEmpty &&
              (selectedCategory == null ||
                  !filteredCats.any((c) => c.id == selectedCategory!.id))) {
            selectedCategory = filteredCats.first;
          }
          final otherAccounts =
              accounts.where((a) => a.id != selectedAccount.id).toList();
          if (txType == 'transfer' &&
              otherAccounts.isNotEmpty &&
              (destAccount == null || destAccount!.id == selectedAccount.id)) {
            destAccount = otherAccounts.first;
          }
          final crossCurrencyTransfer = txType == 'transfer' &&
              destAccount != null &&
              destAccount!.currency != selectedAccount.currency;

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEditing ? 'Edit Transaction' : 'Add Transaction',
                style: FinLabText.bold20.copyWith(
                  color: FinLabColors.textPrimary,
                ),
              ),
              const SizedBox(height: 14),
              if (!isEditing) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final entry in const [
                      ('expense', 'Expense'),
                      ('income', 'Income'),
                      ('transfer', 'Transfer'),
                      ('refund', 'Refund'),
                    ])
                      ChoiceChip(
                        label: Text(entry.$2),
                        selected: txType == entry.$1,
                        selectedColor: FinLabColors.primarySoft,
                        onSelected: (_) => setSheetState(() {
                          txType = entry.$1;
                          selectedCategory = categories
                              .where((c) => c.type == txType)
                              .firstOrNull;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
              AuthField(
                label: 'Amount (${selectedAccount.currency})',
                hint: '0.00',
                icon: Iconsax.dollar_circle,
                controller: amountCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 14),
              FinLabDateField(
                label: 'Date',
                value: txDate,
                onPick: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: txDate,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) {
                    setSheetState(() => txDate = picked);
                  }
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<AccountModel>(
                value: selectedAccount,
                decoration: finLabDropdownDecoration(
                  txType == 'transfer' ? 'From Account' : 'Account',
                ),
                items: (isEditing
                        ? accounts
                            .where((a) => a.currency == existing.currency)
                            .toList()
                        : accounts)
                    .map(
                      (a) => DropdownMenuItem(
                        value: a,
                        child: Text('${a.name} (${a.currency})'),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setSheetState(() => selectedAccount = val);
                  }
                },
              ),
              if (txType == 'transfer') ...[
                const SizedBox(height: 14),
                DropdownButtonFormField<AccountModel>(
                  value: destAccount,
                  decoration: finLabDropdownDecoration('Destination Account'),
                  items: otherAccounts
                      .map(
                        (a) => DropdownMenuItem(
                          value: a,
                          child: Text('${a.name} (${a.currency})'),
                        ),
                      )
                      .toList(),
                  onChanged: (val) => setSheetState(() => destAccount = val),
                ),
                if (crossCurrencyTransfer) ...[
                  const SizedBox(height: 14),
                  AuthField(
                    label: 'Destination Amount (${destAccount!.currency})',
                    hint: '0.00',
                    icon: Iconsax.dollar_circle,
                    controller: destAmountCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                  ),
                ],
              ],
              if (!isEditing && txType == 'refund') ...[
                const SizedBox(height: 14),
                DropdownButtonFormField<TransactionModel>(
                  value: originalExpense,
                  decoration: finLabDropdownDecoration('Original Expense'),
                  items: expenses
                      .map(
                        (e) => DropdownMenuItem(
                          value: e,
                          child: Text(
                            '${e.description} (${formatMoney(e.amount, e.currency)})',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) =>
                      setSheetState(() => originalExpense = val),
                ),
              ],
              if ((txType == 'expense' || txType == 'income') &&
                  filteredCats.isNotEmpty) ...[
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
                  onChanged: (val) =>
                      setSheetState(() => selectedCategory = val),
                ),
              ],
              const SizedBox(height: 14),
              AuthField(
                label: 'Description',
                hint: 'e.g. Grocery shopping, Client invoice, Dinner',
                icon: Iconsax.receipt_item,
                controller: descCtrl,
              ),
              if (formError != null) ...[
                const SizedBox(height: 12),
                AuthStatusBanner(message: formError!, isError: true),
              ],
              const SizedBox(height: 20),
              PrimaryButton(
                label: isEditing ? 'Update Transaction' : 'Save Transaction',
                isLoading: saving,
                onPressed: () async {
                  final amount = double.tryParse(amountCtrl.text.trim());
                  if (amount == null || amount <= 0) {
                    setSheetState(
                      () => formError = 'Enter a valid positive amount.',
                    );
                    return;
                  }
                  if (txType == 'transfer' && destAccount == null) {
                    setSheetState(
                      () => formError = 'Select a distinct destination account.',
                    );
                    return;
                  }
                  if (!isEditing &&
                      txType == 'refund' &&
                      originalExpense == null) {
                    setSheetState(
                      () => formError = 'Select the original expense to refund.',
                    );
                    return;
                  }
                  final destAmt = crossCurrencyTransfer
                      ? double.tryParse(destAmountCtrl.text.trim())
                      : null;
                  if (crossCurrencyTransfer &&
                      (destAmt == null || destAmt <= 0)) {
                    setSheetState(
                      () => formError =
                          'Enter destination amount for cross-currency transfer.',
                    );
                    return;
                  }

                  final desc = descCtrl.text.trim().isEmpty
                      ? (selectedCategory?.name ?? txType)
                      : descCtrl.text;

                  setSheetState(() {
                    saving = true;
                    formError = null;
                  });
                  try {
                    if (isEditing) {
                      await finance.updateTransaction(
                        id: existing.id,
                        amount: amount,
                        accountId: selectedAccount.id,
                        destinationAccountId: destAccount?.id,
                        categoryId: selectedCategory?.id,
                        description: desc,
                        transactionDate: txDate,
                        paymentMethod: existing.paymentMethod,
                        notes: existing.notes,
                        tags: existing.tags,
                      );
                    } else {
                      await finance.createTransaction(
                        type: txType,
                        amount: amount,
                        currency: selectedAccount.currency,
                        accountId: selectedAccount.id,
                        destinationAccountId: destAccount?.id,
                        destinationAmount: destAmt,
                        categoryId: selectedCategory?.id,
                        originalTransactionId: originalExpense?.id,
                        description: desc,
                        transactionDate: txDate,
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
    destAmountCtrl.dispose();

    if (saved == true) {
      widget.onDataChanged?.call();
      await reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: false,
      floatingActionButton: keyboardOpen || _showTrash
          ? null
          : Padding(
              padding: const EdgeInsets.only(bottom: 84),
              child: FloatingActionButton(
                heroTag: 'fab_transactions',
                backgroundColor: FinLabColors.primary,
                foregroundColor: FinLabColors.white,
                onPressed: () => _openTransactionForm(),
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
            Row(
              children: [
                Text(
                  'Transactions',
                  style: FinLabText.bold24.copyWith(
                    color: FinLabColors.textPrimary,
                  ),
                ),
                const Spacer(),
                FilterChip(
                  label: Text(_showTrash ? 'Trash' : 'Active'),
                  selected: _showTrash,
                  selectedColor: FinLabColors.redSoft,
                  onSelected: (v) {
                    setState(() => _showTrash = v);
                    reload();
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: FinLabColors.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: FinLabColors.border),
              ),
              child: TextField(
                controller: _searchController,
                onSubmitted: (_) => reload(),
                decoration: InputDecoration(
                  hintText: 'Search transactions...',
                  hintStyle: FinLabText.regular13.copyWith(
                    color: FinLabColors.textTertiary,
                  ),
                  prefixIcon: const Icon(
                    Iconsax.search_normal_1,
                    size: 18,
                    color: FinLabColors.textTertiary,
                  ),
                  suffixIcon: IconButton(
                    icon: const Icon(Iconsax.refresh, size: 18),
                    onPressed: reload,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final entry in const [
                    ('all', 'All'),
                    ('expense', 'Expense'),
                    ('income', 'Income'),
                    ('transfer', 'Transfer'),
                    ('refund', 'Refund'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(entry.$2),
                        selected: _filterType == entry.$1,
                        selectedColor: FinLabColors.primarySoft,
                        labelStyle: FinLabText.semiBold12.copyWith(
                          color: _filterType == entry.$1
                              ? FinLabColors.primary
                              : FinLabColors.textSecondary,
                        ),
                        onSelected: (_) {
                          setState(() => _filterType = entry.$1);
                          reload();
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: Center(
                  child: CircularProgressIndicator(color: FinLabColors.primary),
                ),
              )
            else if (_error != null)
              FinLabErrorCard(message: _error!, onRetry: reload)
            else if (_items.isEmpty)
              FinLabEmptyState(
                icon: Iconsax.receipt_item,
                title: _showTrash
                    ? 'Trash is empty'
                    : 'No matching transactions',
                subtitle: _showTrash
                    ? 'Deleted transactions appear here.'
                    : 'Tap + to add an expense, income, transfer, or refund.',
                actionLabel: _showTrash ? null : 'Add Transaction',
                onAction: _showTrash ? null : () => _openTransactionForm(),
              )
            else
              for (final tx in _items) ...[
                _TransactionTile(
                  tx: tx,
                  isTrash: _showTrash,
                  onEdit: () => _openTransactionForm(existing: tx),
                  onDelete: () => _deleteTx(tx),
                  onRestore: () => _restoreTx(tx),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({
    required this.tx,
    required this.isTrash,
    required this.onEdit,
    required this.onDelete,
    required this.onRestore,
  });

  final TransactionModel tx;
  final bool isTrash;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final isIncome = tx.type == 'income' || tx.type == 'refund';
    final isTransfer = tx.type == 'transfer';
    final color = isTransfer
        ? FinLabColors.primary
        : (isIncome ? FinLabColors.green : FinLabColors.red);
    final prefix = isTransfer ? '' : (isIncome ? '+' : '-');

    return FinLabCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: isTrash ? null : onEdit,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isTransfer
                  ? Iconsax.arrow_swap_horizontal
                  : (isIncome ? Iconsax.trend_up : Iconsax.trend_down),
              size: 18,
              color: color,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.description.isNotEmpty
                      ? tx.description
                      : tx.categoryName.isNotEmpty
                          ? tx.categoryName
                          : tx.type.toUpperCase(),
                  style: FinLabText.semiBold14.copyWith(
                    color: FinLabColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (tx.categoryName.isNotEmpty) tx.categoryName,
                    if (tx.accountName.isNotEmpty) tx.accountName,
                    if (tx.transactionDate != null)
                      formatShortDate(tx.transactionDate),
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
                '$prefix${formatMoney(tx.amount, tx.currency)}',
                style: FinLabText.bold14.copyWith(color: color),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isTrash)
                    IconButton(
                      onPressed: onRestore,
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Restore',
                      icon: const Icon(
                        Iconsax.refresh,
                        size: 16,
                        color: FinLabColors.primary,
                      ),
                    )
                  else ...[
                    IconButton(
                      onPressed: onEdit,
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Edit',
                      icon: const Icon(
                        Iconsax.edit_2,
                        size: 16,
                        color: FinLabColors.primary,
                      ),
                    ),
                    IconButton(
                      onPressed: onDelete,
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Delete',
                      icon: const Icon(
                        Iconsax.trash,
                        size: 16,
                        color: FinLabColors.red,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
