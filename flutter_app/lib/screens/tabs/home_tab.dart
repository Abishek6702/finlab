import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../models/finlab_models.dart';
import '../../services/api_client.dart';
import '../../services/session_controller.dart';
import '../../theme/finlab_theme.dart';
import '../../widgets/finlab_ui.dart';

/// Dashboard Home tab backed by `/api/dashboard/summary`.
class HomeTab extends StatefulWidget {
  const HomeTab({super.key, required this.onSwitchTab});

  final ValueChanged<int> onSwitchTab;

  @override
  State<HomeTab> createState() => HomeTabState();
}

class HomeTabState extends State<HomeTab> {
  DashboardSummary? _summary;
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
      _loading = _summary == null;
      _error = null;
    });
    try {
      final data = await FinLabScope.of(context).finance.getDashboardSummary();
      if (!mounted) return;
      setState(() {
        _summary = data;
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
        _error = 'Unable to load dashboard summary.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = FinLabScope.of(context);
    final user = session.user;
    final currency = _summary?.baseCurrency ?? user?.baseCurrency ?? 'INR';

    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: FinLabColors.primary),
      );
    }

    return RefreshIndicator(
      color: FinLabColors.primary,
      onRefresh: reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
        children: [
          Text(
            'Hello, ${user?.firstName.isNotEmpty == true ? user!.firstName : 'there'}',
            style: FinLabText.bold24.copyWith(color: FinLabColors.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            'Your ${_summary?.monthName ?? 'monthly'} financial snapshot',
            style: FinLabText.regular13.copyWith(
              color: FinLabColors.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          if (_error != null) ...[
            FinLabErrorCard(message: _error!, onRetry: reload),
            const SizedBox(height: 16),
          ],
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: FinLabColors.splashGradient,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: FinLabColors.primaryDark.withValues(alpha: 0.25),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Net Balance',
                      style: FinLabText.medium13.copyWith(
                        color: FinLabColors.white.withValues(alpha: 0.78),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: FinLabColors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${_summary?.savingsRate ?? 0}% saved',
                        style: FinLabText.semiBold11.copyWith(
                          color: FinLabColors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  formatMoney(_summary?.totalBalance ?? 0, currency),
                  style: FinLabText.bold(30).copyWith(color: FinLabColors.white),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _HeroStat(
                        label: 'Income',
                        value: formatMoney(_summary?.monthlyIncome ?? 0, currency),
                        icon: Iconsax.trend_up,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _HeroStat(
                        label: 'Expenses',
                        value:
                            formatMoney(_summary?.monthlyExpenses ?? 0, currency),
                        icon: Iconsax.trend_down,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _SectionTitle(
            title: 'Accounts',
            actionLabel: 'See all',
            onAction: () => widget.onSwitchTab(2),
          ),
          const SizedBox(height: 10),
          if (_summary == null || _summary!.accounts.isEmpty)
            FinLabEmptyState(
              icon: Iconsax.wallet_2,
              title: 'No accounts yet',
              subtitle: 'Add a bank, cash, or card account to track balances.',
              actionLabel: 'Go to Accounts',
              onAction: () => widget.onSwitchTab(2),
            )
          else
            SizedBox(
              height: 104,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: _summary!.accounts.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, i) {
                  final acc = _summary!.accounts[i];
                  return SizedBox(
                    width: 168,
                    child: FinLabCard(
                      padding: const EdgeInsets.all(14),
                      onTap: () => widget.onSwitchTab(2),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Iconsax.wallet_2,
                                size: 16,
                                color: FinLabColors.primary,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  acc.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: FinLabText.semiBold12.copyWith(
                                    color: FinLabColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            formatMoney(acc.currentBalance, acc.currency),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FinLabText.bold15.copyWith(
                              color: FinLabColors.textPrimary,
                            ),
                          ),
                          Text(
                            acc.type.replaceAll('_', ' ').toUpperCase(),
                            style: FinLabText.medium(10).copyWith(
                              color: FinLabColors.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 24),
          _SectionTitle(
            title: 'Recent Transactions',
            actionLabel: 'View all',
            onAction: () => widget.onSwitchTab(1),
          ),
          const SizedBox(height: 10),
          if (_summary == null || _summary!.recentTransactions.isEmpty)
            FinLabEmptyState(
              icon: Iconsax.receipt_item,
              title: 'No transactions yet',
              subtitle: 'Record your first income, expense, or transfer.',
              actionLabel: 'Add Transaction',
              onAction: () => widget.onSwitchTab(1),
            )
          else
            FinLabCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  for (var i = 0; i < _summary!.recentTransactions.length; i++) ...[
                    _RecentTxRow(tx: _summary!.recentTransactions[i]),
                    if (i < _summary!.recentTransactions.length - 1)
                      const Divider(color: FinLabColors.border, height: 1),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: FinLabColors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: FinLabColors.white),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: FinLabText.regular11.copyWith(
                    color: FinLabColors.white.withValues(alpha: 0.78),
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FinLabText.bold14.copyWith(color: FinLabColors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: FinLabText.bold15.copyWith(color: FinLabColors.textPrimary),
        ),
        const Spacer(),
        GestureDetector(
          onTap: onAction,
          child: Text(
            actionLabel,
            style: FinLabText.semiBold13.copyWith(color: FinLabColors.primary),
          ),
        ),
      ],
    );
  }
}

class _RecentTxRow extends StatelessWidget {
  const _RecentTxRow({required this.tx});

  final TransactionModel tx;

  @override
  Widget build(BuildContext context) {
    final isIncome = tx.type == 'income' || tx.type == 'refund';
    final isTransfer = tx.type == 'transfer';
    final amountColor = isTransfer
        ? FinLabColors.primary
        : (isIncome ? FinLabColors.green : FinLabColors.red);
    final prefix = isTransfer ? '' : (isIncome ? '+' : '-');

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: amountColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isTransfer
                  ? Iconsax.arrow_swap_horizontal
                  : (isIncome ? Iconsax.trend_up : Iconsax.trend_down),
              size: 18,
              color: amountColor,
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
                      : (tx.categoryName.isNotEmpty
                          ? tx.categoryName
                          : tx.type.toUpperCase()),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FinLabText.semiBold14.copyWith(
                    color: FinLabColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (tx.categoryName.isNotEmpty) tx.categoryName,
                    if (tx.accountName.isNotEmpty) tx.accountName,
                  ].join(' • '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FinLabText.regular12.copyWith(
                    color: FinLabColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '$prefix${formatMoney(tx.amount, tx.currency)}',
            style: FinLabText.bold14.copyWith(color: amountColor),
          ),
        ],
      ),
    );
  }
}
