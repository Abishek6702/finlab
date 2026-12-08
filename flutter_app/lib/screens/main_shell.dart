import 'package:flutter/material.dart';

import '../../services/session_controller.dart';
import '../../theme/finlab_theme.dart';
import '../../widgets/finlab_ui.dart';
import 'tabs/accounts_tab.dart';
import 'tabs/budgets_tab.dart';
import 'tabs/home_tab.dart';
import 'tabs/transactions_tab.dart';

/// Main FinLab dashboard shell with top navbar and floating icon-only 4-tab bottom bar.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0;

  final _homeKey = GlobalKey<HomeTabState>();
  final _txKey = GlobalKey<TransactionsTabState>();
  final _accountsKey = GlobalKey<AccountsTabState>();
  final _budgetsKey = GlobalKey<BudgetsTabState>();

  bool _loadedBadge = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadedBadge) {
      _loadedBadge = true;
      _refreshNotificationBadge();
    }
  }

  Future<void> _refreshNotificationBadge() async {
    try {
      final session = FinLabScope.of(context);
      final res = await session.finance.getNotifications();
      session.setUnreadNotifications(res.unreadCount);
    } catch (_) {
      // Ignore notification badge fetch failures on startup.
    }
  }

  void _selectTab(int index) {
    setState(() => _tabIndex = index);
    switch (index) {
      case 0:
        _homeKey.currentState?.reload();
      case 1:
        _txKey.currentState?.reload();
      case 2:
        _accountsKey.currentState?.reload();
      case 3:
        _budgetsKey.currentState?.reload(silent: true);
    }
  }

  void _refreshAllTabs() {
    _homeKey.currentState?.reload();
    _txKey.currentState?.reload();
    _accountsKey.currentState?.reload();
    _budgetsKey.currentState?.reload();
    _refreshNotificationBadge();
  }

  @override
  Widget build(BuildContext context) {
    final session = FinLabScope.of(context);
    final initials = session.user?.initials ?? 'FL';
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      backgroundColor: FinLabColors.background,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                FinLabTopBar(
                  initials: initials,
                  unreadCount: session.unreadNotifications,
                  onNotificationsTap: () async {
                    await Navigator.of(context).pushNamed('/notifications');
                    if (mounted) _refreshNotificationBadge();
                  },
                  onProfileTap: () async {
                    await Navigator.of(context).pushNamed('/profile');
                    if (mounted) _refreshAllTabs();
                  },
                ),
                Expanded(
                  child: IndexedStack(
                    index: _tabIndex,
                    children: [
                      HomeTab(
                        key: _homeKey,
                        onSwitchTab: _selectTab,
                      ),
                      TransactionsTab(
                        key: _txKey,
                        onDataChanged: _refreshAllTabs,
                      ),
                      AccountsTab(
                        key: _accountsKey,
                        onDataChanged: _refreshAllTabs,
                      ),
                      BudgetsTab(key: _budgetsKey),
                    ],
                  ),
                ),
              ],
            ),
            if (!keyboardOpen)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: FloatingBottomNav(
                    currentIndex: _tabIndex,
                    onTap: _selectTab,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
