import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../models/finlab_models.dart';
import '../../services/api_client.dart';
import '../../services/session_controller.dart';
import '../../theme/finlab_theme.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/finlab_ui.dart';

/// Account profile, preferences, and API URL settings page.
class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _countryCtrl = TextEditingController();
  final _timezoneCtrl = TextEditingController();
  final _languageCtrl = TextEditingController();
  final _serverUrlCtrl = TextEditingController();

  String _currency = 'INR';
  String _weekStartsOn = 'Monday';
  String? _statusMessage;
  bool _statusIsError = false;
  bool _saving = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final session = FinLabScope.of(context);
      final user = session.user;
      _firstNameCtrl.text = user?.firstName ?? '';
      _lastNameCtrl.text = user?.lastName ?? '';
      _phoneCtrl.text = user?.phone ?? '';
      _countryCtrl.text = user?.country ?? 'IN';
      _timezoneCtrl.text = user?.timezone ?? 'IST';
      _languageCtrl.text = user?.language ?? 'en';
      _currency = user?.baseCurrency ?? 'INR';
      _weekStartsOn = user?.weekStartsOn ?? 'Monday';
      _serverUrlCtrl.text = session.baseUrl;
    }
  }

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _phoneCtrl.dispose();
    _countryCtrl.dispose();
    _timezoneCtrl.dispose();
    _languageCtrl.dispose();
    _serverUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await confirmDeleteDialog(
      context,
      title: 'Delete Account',
      message:
          'Deactivate your FinLab account and revoke all active sessions on this device? This action cannot be undone.',
      confirmLabel: 'Deactivate Account',
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _saving = true;
      _statusMessage = null;
    });
    try {
      await FinLabScope.of(context).deleteAccount();
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _statusIsError = true;
        _statusMessage = e.message;
      });
    }
  }

  Future<void> _saveSettings() async {
    if (_firstNameCtrl.text.trim().isEmpty || _lastNameCtrl.text.trim().isEmpty) {
      setState(() {
        _statusIsError = true;
        _statusMessage = 'First name and last name are required.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _statusMessage = null;
    });

    final session = FinLabScope.of(context);
    try {
      if (kDebugMode && _serverUrlCtrl.text.trim().isNotEmpty) {
        await session.updateServerUrl(_serverUrlCtrl.text);
      }
      await session.finance.updateProfile(
        firstName: _firstNameCtrl.text,
        lastName: _lastNameCtrl.text,
        phone: _phoneCtrl.text,
      );
      await session.finance.updatePreferences(
        baseCurrency: _currency,
        country: _countryCtrl.text,
        timezone: _timezoneCtrl.text,
        language: _languageCtrl.text,
        weekStartsOn: _weekStartsOn,
      );

      final existing = session.user;
      if (existing != null) {
        session.updateLocalUser(
          FinLabUser(
            id: existing.id,
            firstName: _firstNameCtrl.text.trim(),
            lastName: _lastNameCtrl.text.trim(),
            email: existing.email,
            phone: _phoneCtrl.text.trim(),
            profileImage: existing.profileImage,
            baseCurrency: _currency,
            country: _countryCtrl.text.trim().isEmpty
                ? existing.country
                : _countryCtrl.text.trim(),
            timezone: _timezoneCtrl.text.trim().isEmpty
                ? existing.timezone
                : _timezoneCtrl.text.trim(),
            language: _languageCtrl.text.trim().isEmpty
                ? existing.language
                : _languageCtrl.text.trim(),
            weekStartsOn: _weekStartsOn,
            onboardingCompleted: existing.onboardingCompleted,
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        _statusIsError = false;
        _statusMessage = 'Settings saved successfully.';
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _statusIsError = true;
        _statusMessage = e.message;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FinLabColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const SubPageAppBar(title: 'Settings'),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                children: [
                  if (_statusMessage != null) ...[
                    AuthStatusBanner(
                      message: _statusMessage!,
                      isError: _statusIsError,
                    ),
                    const SizedBox(height: 16),
                  ],
                  FinLabCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Profile Details',
                          style: FinLabText.bold15.copyWith(
                            color: FinLabColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        AuthField(
                          label: 'First Name',
                          hint: 'First Name',
                          icon: Iconsax.user,
                          controller: _firstNameCtrl,
                        ),
                        const SizedBox(height: 14),
                        AuthField(
                          label: 'Last Name',
                          hint: 'Last Name',
                          icon: Iconsax.user,
                          controller: _lastNameCtrl,
                        ),
                        const SizedBox(height: 14),
                        AuthField(
                          label: 'Phone',
                          hint: '+91 9876543210',
                          icon: Iconsax.mobile,
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  FinLabCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Preferences & Connection',
                          style: FinLabText.bold15.copyWith(
                            color: FinLabColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          value: const ['INR', 'USD', 'EUR', 'GBP']
                                  .contains(_currency)
                              ? _currency
                              : 'INR',
                          decoration: finLabDropdownDecoration('Base Currency'),
                          items: const [
                            DropdownMenuItem(value: 'INR', child: Text('INR (₹)')),
                            DropdownMenuItem(value: 'USD', child: Text(r'USD ($)')),
                            DropdownMenuItem(value: 'EUR', child: Text('EUR (€)')),
                            DropdownMenuItem(value: 'GBP', child: Text('GBP (£)')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _currency = v);
                          },
                        ),
                        const SizedBox(height: 14),
                        AuthField(
                          label: 'Country',
                          hint: 'IN, US, GB...',
                          icon: Iconsax.global,
                          controller: _countryCtrl,
                        ),
                        const SizedBox(height: 14),
                        AuthField(
                          label: 'Timezone',
                          hint: 'IST, Asia/Kolkata, UTC...',
                          icon: Iconsax.calendar,
                          controller: _timezoneCtrl,
                        ),
                        const SizedBox(height: 14),
                        AuthField(
                          label: 'Language',
                          hint: 'en',
                          icon: Iconsax.edit,
                          controller: _languageCtrl,
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          value: const ['Monday', 'Sunday'].contains(_weekStartsOn)
                              ? _weekStartsOn
                              : 'Monday',
                          decoration: finLabDropdownDecoration('Week Starts On'),
                          items: const [
                            DropdownMenuItem(
                              value: 'Monday',
                              child: Text('Monday'),
                            ),
                            DropdownMenuItem(
                              value: 'Sunday',
                              child: Text('Sunday'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _weekStartsOn = v);
                          },
                        ),
                        if (kDebugMode) ...[
                          const SizedBox(height: 14),
                          AuthField(
                            label: 'Backend API URL',
                            hint: 'https://finlab-wgrb.onrender.com/api',
                            icon: Iconsax.global,
                            controller: _serverUrlCtrl,
                            keyboardType: TextInputType.url,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  PrimaryButton(
                    label: 'Save Settings',
                    isLoading: _saving,
                    onPressed: _saveSettings,
                  ),
                  const SizedBox(height: 18),
                  FinLabCard(
                    padding: EdgeInsets.zero,
                    onTap: _saving ? null : _confirmDeleteAccount,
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
                              Iconsax.trash,
                              size: 18,
                              color: FinLabColors.red,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              'Delete Account',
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
