import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../services/api_client.dart';
import '../../services/session_controller.dart';
import '../../theme/finlab_theme.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/finlab_ui.dart';

/// Change Password screen backed by `POST /api/auth/change-password`.
class ChangePasswordView extends StatefulWidget {
  const ChangePasswordView({super.key});

  @override
  State<ChangePasswordView> createState() => _ChangePasswordViewState();
}

class _ChangePasswordViewState extends State<ChangePasswordView> {
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  String? _currentError;
  String? _newError;
  String? _confirmError;
  String? _statusMessage;
  bool _statusIsError = false;
  bool _saving = false;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final currErr = AuthValidators.loginPassword(_currentCtrl.text);
    final newErr = AuthValidators.strongPassword(_newCtrl.text);
    final confErr =
        AuthValidators.confirmPassword(_confirmCtrl.text, _newCtrl.text);

    setState(() {
      _currentError = currErr;
      _newError = newErr;
      _confirmError = confErr;
      _statusMessage = null;
    });

    if (currErr != null || newErr != null || confErr != null || _saving) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    try {
      await FinLabScope.of(context).finance.changePassword(
            currentPassword: _currentCtrl.text,
            newPassword: _newCtrl.text,
          );
      if (!mounted) return;
      _currentCtrl.clear();
      _newCtrl.clear();
      _confirmCtrl.clear();
      setState(() {
        _statusIsError = false;
        _statusMessage = 'Password updated successfully.';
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
            const SubPageAppBar(title: 'Change Password'),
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
                        AuthField(
                          label: 'Current Password',
                          hint: 'Enter current password',
                          icon: Iconsax.lock,
                          controller: _currentCtrl,
                          obscureText: true,
                          errorText: _currentError,
                          onChanged: (_) {
                            if (_currentError != null) {
                              setState(() => _currentError = null);
                            }
                          },
                        ),
                        const SizedBox(height: 16),
                        AuthField(
                          label: 'New Password',
                          hint: 'Min. 8 chars, upper, lower & digit',
                          icon: Iconsax.lock_1,
                          controller: _newCtrl,
                          obscureText: true,
                          errorText: _newError,
                          onChanged: (_) {
                            if (_newError != null) {
                              setState(() => _newError = null);
                            }
                          },
                        ),
                        const SizedBox(height: 16),
                        AuthField(
                          label: 'Confirm New Password',
                          hint: 'Repeat new password',
                          icon: Iconsax.lock_1,
                          controller: _confirmCtrl,
                          obscureText: true,
                          errorText: _confirmError,
                          onChanged: (_) {
                            if (_confirmError != null) {
                              setState(() => _confirmError = null);
                            }
                          },
                          onSubmitted: (_) => _submit(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  PrimaryButton(
                    label: 'Update Password',
                    icon: Iconsax.key,
                    isLoading: _saving,
                    onPressed: _submit,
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
