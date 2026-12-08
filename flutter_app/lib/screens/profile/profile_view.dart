import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../services/session_controller.dart';
import '../../theme/finlab_theme.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/finlab_ui.dart';

/// Grouped Cupertino-style Profile hub with Finance Tools, Settings, Change Password, and Sign Out.
class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await confirmDeleteDialog(
      context,
      title: 'Sign Out',
      message: 'Sign out of your FinLab session on this device?',
      confirmLabel: 'Sign Out',
    );

    if (confirmed && context.mounted) {
      await FinLabScope.of(context).logout();
      if (context.mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = FinLabScope.of(context);
    final user = session.user;

    return Scaffold(
      backgroundColor: FinLabColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const SubPageAppBar(title: 'Profile'),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                children: [
                  FinLabCard(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: FinLabColors.splashGradient,
                            ),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            user?.initials ?? 'FL',
                            style: FinLabText.bold20.copyWith(
                              color: FinLabColors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.fullName ?? 'FinLab User',
                                style: FinLabText.bold15.copyWith(
                                  color: FinLabColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                user?.email ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: FinLabText.regular13.copyWith(
                                  color: FinLabColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: FinLabColors.primarySoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            user?.baseCurrency ?? 'INR',
                            style: FinLabText.bold(11).copyWith(
                              color: FinLabColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const _SectionLabel('FINANCE TOOLS'),
                  const SizedBox(height: 8),
                  _GroupedSectionCard(
                    items: [
                      _ProfileMenuItem(
                        icon: Iconsax.category,
                        title: 'Categories',
                        subtitle: 'Manage income & expense categories',
                        onTap: () =>
                            Navigator.of(context).pushNamed('/categories'),
                      ),
                      _ProfileMenuItem(
                        icon: Iconsax.coin_1,
                        title: 'Savings Goals',
                        subtitle: 'Track goals, pause/resume & contributions',
                        onTap: () =>
                            Navigator.of(context).pushNamed('/savings-goals'),
                      ),
                      _ProfileMenuItem(
                        icon: Iconsax.repeat,
                        title: 'Recurring Transactions',
                        subtitle: 'Schedules, pending & upcoming occurrences',
                        onTap: () =>
                            Navigator.of(context).pushNamed('/recurring'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const _SectionLabel('PREFERENCES & ACCOUNT'),
                  const SizedBox(height: 8),
                  _GroupedSectionCard(
                    items: [
                      _ProfileMenuItem(
                        icon: Iconsax.setting_2,
                        title: 'Settings',
                        subtitle: 'Profile, currency, timezone & server URL',
                        onTap: () =>
                            Navigator.of(context).pushNamed('/settings'),
                      ),
                      _ProfileMenuItem(
                        icon: Iconsax.lock_1,
                        title: 'Change Password',
                        subtitle: 'Update your account password securely',
                        onTap: () =>
                            Navigator.of(context).pushNamed('/change-password'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  FinLabCard(
                    padding: EdgeInsets.zero,
                    onTap: () => _confirmSignOut(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 15,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: FinLabColors.redSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Iconsax.logout,
                              size: 18,
                              color: FinLabColors.red,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              'Sign Out',
                              style: FinLabText.bold14.copyWith(
                                color: FinLabColors.red,
                              ),
                            ),
                          ),
                          const Icon(
                            Iconsax.arrow_right_3,
                            size: 18,
                            color: FinLabColors.red,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: FinLabText.semiBold11.copyWith(
          color: FinLabColors.textSecondary,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _ProfileMenuItem {
  const _ProfileMenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

class _GroupedSectionCard extends StatelessWidget {
  const _GroupedSectionCard({required this.items});

  final List<_ProfileMenuItem> items;

  @override
  Widget build(BuildContext context) {
    return FinLabCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            BouncingAnimation(
              onTap: items[i].onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: FinLabColors.primarySoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        items[i].icon,
                        size: 18,
                        color: FinLabColors.primary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            items[i].title,
                            style: FinLabText.semiBold14.copyWith(
                              color: FinLabColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            items[i].subtitle,
                            style: FinLabText.regular12.copyWith(
                              color: FinLabColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Iconsax.arrow_right_3,
                      size: 18,
                      color: FinLabColors.textTertiary,
                    ),
                  ],
                ),
              ),
            ),
            if (i < items.length - 1)
              const Divider(
                color: FinLabColors.border,
                height: 1,
                indent: 66,
              ),
          ],
        ],
      ),
    );
  }
}
