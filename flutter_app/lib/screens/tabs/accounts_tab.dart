import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../models/finlab_models.dart';
import '../../services/api_client.dart';
import '../../services/session_controller.dart';
import '../../theme/finlab_theme.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/finlab_ui.dart';

/// Accounts tab backed by `/api/accounts` with create, edit, archive/restore, and balance adjust.
class AccountsTab extends StatefulWidget {
  const AccountsTab({super.key, this.onDataChanged});

  final VoidCallback? onDataChanged;

  @override
  State<AccountsTab> createState() => AccountsTabState();
}

class AccountsTabState extends State<AccountsTab> {
  List<AccountModel> _accounts = const [];
  bool _showArchived = false;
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

  Future<void> reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await FinLabScope.of(context)
          .finance
          .getAccounts(isArchived: _showArchived);
      if (!mounted) return;
      setState(() {
        _accounts = list;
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
        _error = 'Unable to load accounts.';
        _loading = false;
      });
    }
  }

  Future<void> _openAccountForm({AccountModel? existing}) async {
    final session = FinLabScope.of(context);
    final isEditing = existing != null;

    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final balanceCtrl = TextEditingController(
      text: existing != null ? existing.openingBalance.toString() : '0',
    );
    final descCtrl = TextEditingController(text: existing?.description ?? '');

    var accountType = existing?.type ?? 'bank';
    var currency = existing?.currency ?? session.user?.baseCurrency ?? 'INR';
    var isDefault = existing?.isDefault ?? false;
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
              isEditing ? 'Edit Account' : 'New Account',
              style: FinLabText.bold20.copyWith(color: FinLabColors.textPrimary),
            ),
            const SizedBox(height: 16),
            AuthField(
              label: 'Account Name',
              hint: 'HDFC Savings, Cash Wallet...',
              icon: Iconsax.wallet_2,
              controller: nameCtrl,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: const [
                'bank',
                'cash',
                'upi',
                'wallet',
                'credit_card',
                'other',
              ].contains(accountType)
                  ? accountType
                  : 'bank',
              decoration: finLabDropdownDecoration('Account Type'),
              items: const [
                DropdownMenuItem(value: 'bank', child: Text('Bank')),
                DropdownMenuItem(value: 'cash', child: Text('Cash')),
                DropdownMenuItem(value: 'upi', child: Text('UPI')),
                DropdownMenuItem(value: 'wallet', child: Text('Wallet')),
                DropdownMenuItem(
                  value: 'credit_card',
                  child: Text('Credit Card'),
                ),
                DropdownMenuItem(value: 'other', child: Text('Other')),
              ],
              onChanged: (v) {
                if (v != null) setSheetState(() => accountType = v);
              },
            ),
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
              onChanged: (isEditing && existing.hasTransactions)
                  ? null
                  : (v) {
                      if (v != null) setSheetState(() => currency = v);
                    },
            ),
            if (!isEditing) ...[
              const SizedBox(height: 14),
              AuthField(
                label: 'Opening Balance ($currency)',
                hint: '0.00',
                icon: Iconsax.dollar_circle,
                controller: balanceCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
            ],
            const SizedBox(height: 14),
            AuthField(
              label: 'Description (optional)',
              hint: 'Primary salary account...',
              icon: Iconsax.edit,
              controller: descCtrl,
            ),
            const SizedBox(height: 10),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeColor: FinLabColors.primary,
              title: Text(
                'Set as Default Account',
                style: FinLabText.semiBold13.copyWith(
                  color: FinLabColors.textPrimary,
                ),
              ),
              value: isDefault,
              onChanged: (v) => setSheetState(() => isDefault = v),
            ),
            if (formError != null) ...[
              const SizedBox(height: 10),
              AuthStatusBanner(message: formError!, isError: true),
            ],
            const SizedBox(height: 18),
            PrimaryButton(
              label: isEditing ? 'Update Account' : 'Create Account',
              isLoading: saving,
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) {
                  setSheetState(() => formError = 'Account name is required.');
                  return;
                }
                final balance = double.tryParse(balanceCtrl.text.trim()) ?? 0;
                setSheetState(() {
                  saving = true;
                  formError = null;
                });
                try {
                  if (isEditing) {
                    await session.finance.updateAccount(
                      id: existing.id,
                      name: nameCtrl.text,
                      type: accountType,
                      currency: currency,
                      description: descCtrl.text,
                      isDefault: isDefault,
                    );
                  } else {
                    await session.finance.createAccount(
                      name: nameCtrl.text,
                      type: accountType,
                      currency: currency,
                      openingBalance: balance,
                      description: descCtrl.text,
                      isDefault: isDefault,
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
    balanceCtrl.dispose();
    descCtrl.dispose();

    if (saved == true) {
      widget.onDataChanged?.call();
      await reload();
    }
  }

  Future<void> _openAdjustBalanceSheet(AccountModel acc) async {
    final balanceCtrl =
        TextEditingController(text: acc.currentBalance.toString());
    final reasonCtrl = TextEditingController();
    String? formError;
    var saving = false;

    final adjusted = await showFinLabSheet<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Adjust Balance • ${acc.name}',
              style: FinLabText.bold20.copyWith(color: FinLabColors.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              'Current: ${formatMoney(acc.currentBalance, acc.currency)}',
              style: FinLabText.regular13.copyWith(
                color: FinLabColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            AuthField(
              label: 'New Reconciled Balance (${acc.currency})',
              hint: '0.00',
              icon: Iconsax.dollar_circle,
              controller: balanceCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 14),
            AuthField(
              label: 'Reason',
              hint: 'Bank reconciliation, cash count...',
              icon: Iconsax.edit,
              controller: reasonCtrl,
            ),
            if (formError != null) ...[
              const SizedBox(height: 12),
              AuthStatusBanner(message: formError!, isError: true),
            ],
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Apply Balance Adjustment',
              isLoading: saving,
              onPressed: () async {
                final nextBal = double.tryParse(balanceCtrl.text.trim());
                if (nextBal == null) {
                  setSheetState(
                    () => formError = 'Enter a valid numeric balance.',
                  );
                  return;
                }
                setSheetState(() {
                  saving = true;
                  formError = null;
                });
                try {
                  await FinLabScope.of(context).finance.adjustAccountBalance(
                        id: acc.id,
                        newBalance: nextBal,
                        reason: reasonCtrl.text,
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

    balanceCtrl.dispose();
    reasonCtrl.dispose();

    if (adjusted == true) {
      widget.onDataChanged?.call();
      await reload();
    }
  }

  Future<void> _toggleArchive(AccountModel acc) async {
    final action = acc.isArchived ? 'Restore' : 'Archive';
    final confirmed = await confirmDeleteDialog(
      context,
      title: '$action Account',
      message: acc.isArchived
          ? 'Restore "${acc.name}" back to your active accounts?'
          : 'Archive "${acc.name}"? Existing transactions remain preserved.',
      confirmLabel: action,
    );
    if (!confirmed || !mounted) return;
    try {
      await FinLabScope.of(context).finance.toggleArchiveAccount(acc.id);
      widget.onDataChanged?.call();
      await reload();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = FinLabScope.of(context).user?.baseCurrency ?? 'INR';
    final total = _accounts.fold<double>(
      0,
      (sum, acc) => acc.type == 'credit_card'
          ? sum - acc.currentBalance
          : sum + acc.currentBalance,
    );
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: false,
      floatingActionButton: keyboardOpen || _showArchived
          ? null
          : Padding(
              padding: const EdgeInsets.only(bottom: 84),
              child: FloatingActionButton(
                heroTag: 'fab_accounts',
                backgroundColor: FinLabColors.primary,
                foregroundColor: FinLabColors.white,
                onPressed: () => _openAccountForm(),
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
                  'Accounts',
                  style: FinLabText.bold24.copyWith(
                    color: FinLabColors.textPrimary,
                  ),
                ),
                const Spacer(),
                FilterChip(
                  label: Text(_showArchived ? 'Archived' : 'Active'),
                  selected: _showArchived,
                  selectedColor: FinLabColors.primarySoft,
                  onSelected: (v) {
                    setState(() => _showArchived = v);
                    reload();
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),
            FinLabCard(
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: FinLabColors.primarySoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Iconsax.bank,
                      size: 22,
                      color: FinLabColors.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _showArchived
                            ? 'Archived Accounts Balance'
                            : 'Total Net Across Accounts',
                        style: FinLabText.regular12.copyWith(
                          color: FinLabColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatMoney(total, currency),
                        style: FinLabText.bold20.copyWith(
                          color: FinLabColors.textPrimary,
                        ),
                      ),
                    ],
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
            else if (_accounts.isEmpty)
              FinLabEmptyState(
                icon: Iconsax.wallet_2,
                title: _showArchived
                    ? 'No archived accounts'
                    : 'No accounts added yet',
                subtitle: _showArchived
                    ? 'Archived accounts can be restored here.'
                    : 'Add a bank, cash, UPI, or card account to begin.',
                actionLabel: _showArchived ? null : 'Add Account',
                onAction: _showArchived ? null : () => _openAccountForm(),
              )
            else
              for (final acc in _accounts) ...[
                FinLabCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: FinLabColors.primarySoft,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: const Icon(
                              Iconsax.wallet_2,
                              size: 20,
                              color: FinLabColors.primary,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        acc.name,
                                        style: FinLabText.bold15.copyWith(
                                          color: FinLabColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    if (acc.isDefault) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: FinLabColors.primarySoft,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          'DEFAULT',
                                          style: FinLabText.bold(9).copyWith(
                                            color: FinLabColors.primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${acc.type.replaceAll('_', ' ').toUpperCase()} • ${acc.currency}',
                                  style: FinLabText.regular12.copyWith(
                                    color: FinLabColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            formatMoney(acc.currentBalance, acc.currency),
                            style: FinLabText.bold15.copyWith(
                              color: acc.type == 'credit_card'
                                  ? FinLabColors.red
                                  : FinLabColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Divider(color: FinLabColors.border, height: 1),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (!acc.isArchived) ...[
                            TextButton.icon(
                              onPressed: () => _openAdjustBalanceSheet(acc),
                              icon: const Icon(Iconsax.dollar_circle, size: 15),
                              label: const Text('Adjust'),
                              style: TextButton.styleFrom(
                                foregroundColor: FinLabColors.primary,
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => _openAccountForm(existing: acc),
                              icon: const Icon(Iconsax.edit_2, size: 15),
                              label: const Text('Edit'),
                              style: TextButton.styleFrom(
                                foregroundColor: FinLabColors.primary,
                              ),
                            ),
                          ],
                          TextButton.icon(
                            onPressed: () => _toggleArchive(acc),
                            icon: Icon(
                              acc.isArchived
                                  ? Iconsax.refresh
                                  : Iconsax.archive_1,
                              size: 15,
                            ),
                            label: Text(
                              acc.isArchived ? 'Restore' : 'Archive',
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: acc.isArchived
                                  ? FinLabColors.primary
                                  : FinLabColors.textSecondary,
                            ),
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
    );
  }
}
