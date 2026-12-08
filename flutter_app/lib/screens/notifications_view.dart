import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../models/finlab_models.dart';
import '../services/api_client.dart';
import '../services/session_controller.dart';
import '../theme/finlab_theme.dart';
import '../widgets/finlab_ui.dart';

/// Notifications center backed by `/api/notifications`.
class NotificationsView extends StatefulWidget {
  const NotificationsView({super.key});

  @override
  State<NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<NotificationsView> {
  List<NotificationModel> _items = const [];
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
      final session = FinLabScope.of(context);
      final res = await session.finance.getNotifications();
      session.setUnreadNotifications(res.unreadCount);
      if (!mounted) return;
      setState(() {
        _items = res.items;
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
        _error = 'Unable to load notifications.';
        _loading = false;
      });
    }
  }

  Future<void> _markAllRead() async {
    try {
      await FinLabScope.of(context).finance.markAllNotificationsRead();
      await _reload();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _markRead(NotificationModel item) async {
    if (item.isRead) return;
    try {
      await FinLabScope.of(context).finance.markNotificationRead(item.id);
      await _reload();
    } catch (_) {}
  }

  Future<void> _delete(String id) async {
    final confirmed = await confirmDeleteDialog(
      context,
      title: 'Delete Notification',
      message: 'Remove this notification from your inbox?',
    );
    if (!confirmed || !mounted) return;
    try {
      await FinLabScope.of(context).finance.deleteNotification(id);
      await _reload();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FinLabColors.background,
      body: SafeArea(
        child: Column(
          children: [
            SubPageAppBar(
              title: 'Notifications',
              trailing: _items.any((n) => !n.isRead)
                  ? TextButton(
                      onPressed: _markAllRead,
                      child: Text(
                        'Mark all read',
                        style: FinLabText.semiBold12.copyWith(
                          color: FinLabColors.primary,
                        ),
                      ),
                    )
                  : null,
            ),
            Expanded(
              child: RefreshIndicator(
                color: FinLabColors.primary,
                onRefresh: _reload,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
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
                    else if (_items.isEmpty)
                      const FinLabEmptyState(
                        icon: Iconsax.notification,
                        title: 'All caught up',
                        subtitle:
                            'Budget alerts and recurring reminders appear here.',
                      )
                    else
                      for (final n in _items) ...[
                        FinLabCard(
                          onTap: () => _markRead(n),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: n.isRead
                                      ? FinLabColors.surfaceRaised
                                      : FinLabColors.primarySoft,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(
                                  Iconsax.notification,
                                  size: 18,
                                  color: n.isRead
                                      ? FinLabColors.textTertiary
                                      : FinLabColors.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            n.title,
                                            style: FinLabText.bold14.copyWith(
                                              color: FinLabColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                        if (!n.isRead)
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: const BoxDecoration(
                                              color: FinLabColors.primary,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                      ],
                                    ),
                                    if (n.message.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        n.message,
                                        style: FinLabText.regular12.copyWith(
                                          color: FinLabColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () => _delete(n.id),
                                icon: const Icon(
                                  Iconsax.trash,
                                  size: 16,
                                  color: FinLabColors.textTertiary,
                                ),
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
