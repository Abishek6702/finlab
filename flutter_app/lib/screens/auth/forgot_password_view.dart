import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../services/session_controller.dart';
import '../../theme/finlab_theme.dart';
import '../../widgets/auth_widgets.dart';

/// FinLab password-recovery request screen connected to `/api/auth/forgot-password`.
class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key});

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  final _emailController = TextEditingController();
  String? _emailError;
  String? _successMessage;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSendResetLink() async {
    final emailErr = AuthValidators.email(_emailController.text);
    setState(() => _emailError = emailErr);
    if (emailErr != null || _isSubmitting) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    String message;
    try {
      message = await FinLabScope.of(context)
          .forgotPassword(_emailController.text);
    } catch (_) {
      // Preserve anti-enumeration response matching the FinLab web app.
      message =
          'If an account exists with ${_emailController.text.trim().toLowerCase()}, a password reset link has been sent.';
    }

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _successMessage = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FinLabColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              AnimatedEntry(
                child: Row(
                  children: [
                    CustomIconButton(
                      icon: Iconsax.arrow_left,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              AnimatedEntry(
                index: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FinLabBrandBadge(icon: Iconsax.key, soft: true),
                    const SizedBox(height: 24),
                    Text(
                      'Reset your password',
                      style: FinLabText.bold24.copyWith(
                        color: FinLabColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Enter your email to receive recovery instructions.',
                      style: FinLabText.regular14.copyWith(
                        color: FinLabColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              if (_successMessage != null) ...[
                AnimatedEntry(
                  index: 2,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: FinLabColors.greenSoft,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: FinLabColors.green.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Iconsax.tick_circle,
                              size: 20,
                              color: FinLabColors.green,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Check your inbox',
                              style: FinLabText.bold14.copyWith(
                                color: FinLabColors.green,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _successMessage!,
                          style: FinLabText.regular13.copyWith(
                            color: FinLabColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                AnimatedEntry(
                  index: 3,
                  child: PrimaryButton(
                    label: 'Return to Sign In',
                    icon: Iconsax.login,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ] else ...[
                AnimatedEntry(
                  index: 2,
                  child: AuthField(
                    label: 'Registered Email',
                    hint: 'you@example.com',
                    icon: Iconsax.sms,
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    errorText: _emailError,
                    onChanged: (_) {
                      if (_emailError != null) {
                        setState(() => _emailError = null);
                      }
                    },
                    onSubmitted: (_) => _handleSendResetLink(),
                  ),
                ),
                const SizedBox(height: 24),
                AnimatedEntry(
                  index: 3,
                  child: PrimaryButton(
                    label: 'Send Reset Link',
                    icon: Iconsax.send_2,
                    isLoading: _isSubmitting,
                    onPressed: _handleSendResetLink,
                  ),
                ),
                const SizedBox(height: 24),
                AnimatedEntry(
                  index: 4,
                  child: Center(
                    child: CustomTextButton(
                      label: 'Back to Sign In',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
