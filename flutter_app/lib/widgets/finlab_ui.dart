import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../models/finlab_models.dart';
import '../theme/finlab_theme.dart';
import 'auth_widgets.dart';

/// Top navigation bar: FinLab logo on the left, Notifications & Profile on the right.
class FinLabTopBar extends StatelessWidget {
  const FinLabTopBar({
    super.key,
    required this.initials,
    required this.unreadCount,
    required this.onNotificationsTap,
    required this.onProfileTap,
  });

  final String initials;
  final int unreadCount;
  final VoidCallback onNotificationsTap;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: FinLabColors.splashGradient,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: FinLabColors.primaryDark.withValues(alpha: 0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Iconsax.wallet_3,
                  size: 20,
                  color: FinLabColors.white,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'FinLab',
                style: FinLabText.bold20.copyWith(
                  color: FinLabColors.textPrimary,
                  letterSpacing: -0.4,
                ),
              ),
            ],
          ),
          const Spacer(),
          BouncingAnimation(
            onTap: onNotificationsTap,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: FinLabColors.card,
                    shape: BoxShape.circle,
                    border: Border.all(color: FinLabColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Iconsax.notification,
                    size: 20,
                    color: FinLabColors.textPrimary,
                  ),
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      constraints: const BoxConstraints(minWidth: 18),
                      decoration: BoxDecoration(
                        color: FinLabColors.red,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: FinLabColors.card, width: 1.5),
                      ),
                      child: Text(
                        unreadCount > 9 ? '9+' : '$unreadCount',
                        textAlign: TextAlign.center,
                        style: FinLabText.bold(10).copyWith(
                          color: FinLabColors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          BouncingAnimation(
            onTap: onProfileTap,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: FinLabColors.splashGradient,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: FinLabColors.primaryDark.withValues(alpha: 0.22),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                initials,
                style: FinLabText.bold14.copyWith(color: FinLabColors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Icon-only floating pill bottom navigation bar for Home, Transaction, Account, and Budget.
class FloatingBottomNav extends StatelessWidget {
  const FloatingBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const _items = [
    (label: 'Home', icon: Iconsax.home_2),
    (label: 'Transaction', icon: Iconsax.receipt_item),
    (label: 'Account', icon: Iconsax.wallet_2),
    (label: 'Budget', icon: Iconsax.chart_2),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 0, 24, 14),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: FinLabColors.card,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: FinLabColors.border),
        boxShadow: [
          BoxShadow(
            color: FinLabColors.primaryDark.withValues(alpha: 0.14),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(_items.length, (i) {
          final item = _items[i];
          final active = currentIndex == i;
          return Expanded(
            child: Tooltip(
              message: item.label,
              child: GestureDetector(
                onTap: () => onTap(i),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: active ? FinLabColors.primarySoft : Colors.transparent,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Icon(
                    item.icon,
                    size: 23,
                    color: active
                        ? FinLabColors.primary
                        : FinLabColors.textTertiary,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Standard FinLab surface card.
class FinLabCard extends StatelessWidget {
  const FinLabCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: FinLabColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: FinLabColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
    if (onTap == null) return card;
    return BouncingAnimation(onTap: onTap, child: card);
  }
}

/// Secondary page header with circular back button, title, and optional trailing widget.
class SubPageAppBar extends StatelessWidget {
  const SubPageAppBar({
    super.key,
    required this.title,
    this.trailing,
  });

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Row(
        children: [
          CustomIconButton(
            icon: Iconsax.arrow_left,
            size: 42,
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: FinLabText.bold20.copyWith(color: FinLabColors.textPrimary),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Empty state placeholder card.
class FinLabEmptyState extends StatelessWidget {
  const FinLabEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return FinLabCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: FinLabColors.primarySoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, size: 26, color: FinLabColors.primary),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: FinLabText.bold15.copyWith(color: FinLabColors.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: FinLabText.regular13.copyWith(
              color: FinLabColors.textSecondary,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 18),
            PrimaryButton(label: actionLabel!, onPressed: onAction, height: 46),
          ],
        ],
      ),
    );
  }
}

/// Inline retryable error card when backend calls fail.
class FinLabErrorCard extends StatelessWidget {
  const FinLabErrorCard({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return FinLabCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Iconsax.warning_2, size: 20, color: FinLabColors.red),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: FinLabText.medium13.copyWith(color: FinLabColors.red),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Iconsax.refresh, size: 16),
              label: const Text('Retry'),
              style: TextButton.styleFrom(
                foregroundColor: FinLabColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tappable date selector styled consistently with [AuthField].
class FinLabDateField extends StatelessWidget {
  const FinLabDateField({
    super.key,
    required this.label,
    required this.value,
    required this.onPick,
    this.onClear,
    this.placeholder = 'Select date',
  });

  final String label;
  final DateTime? value;
  final VoidCallback onPick;
  final VoidCallback? onClear;
  final String placeholder;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: FinLabText.semiBold12.copyWith(color: FinLabColors.textPrimary),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: onPick,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: FinLabColors.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: FinLabColors.border),
            ),
            child: Row(
              children: [
                const Icon(
                  Iconsax.calendar,
                  size: 19,
                  color: FinLabColors.textTertiary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    value != null ? formatShortDate(value) : placeholder,
                    style: FinLabText.regular14.copyWith(
                      color: value != null
                          ? FinLabColors.textPrimary
                          : FinLabColors.textTertiary,
                    ),
                  ),
                ),
                if (value != null && onClear != null)
                  GestureDetector(
                    onTap: onClear,
                    child: const Icon(
                      Icons.close,
                      size: 18,
                      color: FinLabColors.textTertiary,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Opens a modal bottom sheet safely padded above both the keyboard and Android navigation bar.
Future<T?> showFinLabSheet<T>({
  required BuildContext context,
  required Widget Function(BuildContext sheetContext) builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: FinLabColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
      final bottomSystem = MediaQuery.viewPaddingOf(ctx).bottom;
      return ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.90,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            bottomInset + bottomSystem + 20,
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: builder(ctx),
          ),
        ),
      );
    },
  );
}

/// Shared delete confirmation dialog used across all FinLab entities.
Future<bool> confirmDeleteDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Delete',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: FinLabColors.card,
      title: Text(
        title,
        style: FinLabText.bold15.copyWith(color: FinLabColors.textPrimary),
      ),
      content: Text(
        message,
        style: FinLabText.regular13.copyWith(
          color: FinLabColors.textSecondary,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: FinLabColors.red),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result == true;
}

/// Shared currency dropdown options matching FinLab accounts and budgets.
InputDecoration finLabDropdownDecoration(String label) {
  return InputDecoration(
    labelText: label,
    labelStyle: FinLabText.medium13.copyWith(color: FinLabColors.textSecondary),
    filled: true,
    fillColor: FinLabColors.card,
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: FinLabColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: FinLabColors.primary, width: 1.4),
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: FinLabColors.border),
    ),
  );
}
