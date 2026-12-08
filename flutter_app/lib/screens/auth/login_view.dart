import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax/iconsax.dart';

import '../../services/api_client.dart';
import '../../services/session_controller.dart';
import '../../theme/finlab_theme.dart';
import '../../widgets/auth_widgets.dart';

/// FinLab sign-in screen connected to `/api/auth/login` and `/api/auth/google`.
class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _emailError;
  String? _passwordError;
  String? _serverError;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignIn() async {
    final emailErr = AuthValidators.email(_emailController.text);
    final passErr = AuthValidators.loginPassword(_passwordController.text);

    setState(() {
      _emailError = emailErr;
      _passwordError = passErr;
      _serverError = null;
    });

    if (emailErr != null || passErr != null || _isSubmitting) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    try {
      await FinLabScope.of(context).login(
        email: _emailController.text,
        password: _passwordController.text,
      );
      TextInput.finishAutofillContext();
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/dashboard', (_) => false);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _serverError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _serverError = 'Unable to sign in right now.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _handleGoogleSignIn() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _serverError = null;
    });

    try {
      final signedIn =
          await FinLabScope.of(context).signInWithGoogleInteractive();
      if (!mounted || !signedIn) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/dashboard', (_) => false);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _serverError = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _serverError = 'Google sign-in failed: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _openServerUrlDialog() async {
    final session = FinLabScope.of(context);
    final ctrl = TextEditingController(text: session.baseUrl);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: FinLabColors.card,
        title: Text(
          'Backend API URL',
          style: FinLabText.bold15.copyWith(color: FinLabColors.textPrimary),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Use http://127.0.0.1:9003/api with USB adb reverse, or your PC LAN IP.',
              style: FinLabText.regular12.copyWith(
                color: FinLabColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              style: FinLabText.regular13.copyWith(
                color: FinLabColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'http://127.0.0.1:9003/api',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: FinLabColors.primary,
            ),
            onPressed: () => Navigator.of(ctx).pop(ctrl.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (updated != null && updated.trim().isNotEmpty && mounted) {
      await session.updateServerUrl(updated);
    }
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
              const SizedBox(height: 20),
              if (kDebugMode)
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    CustomIconButton(
                      icon: Iconsax.setting_2,
                      size: 40,
                      onPressed: _openServerUrlDialog,
                    ),
                  ],
                ),
              const SizedBox(height: 8),
              AnimatedEntry(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FinLabBrandBadge(icon: Iconsax.wallet_3),
                    const SizedBox(height: 24),
                    Text(
                      'Welcome back',
                      style: FinLabText.bold24.copyWith(
                        color: FinLabColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Take control of your finances, one step at a time.',
                      style: FinLabText.regular14.copyWith(
                        color: FinLabColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              if (_serverError != null) ...[
                AuthStatusBanner(message: _serverError!, isError: true),
                const SizedBox(height: 20),
              ],
              AutofillGroup(
                child: Column(
                  children: [
                    AnimatedEntry(
                      index: 1,
                      child: AuthField(
                        label: 'Email',
                        hint: 'you@example.com',
                        icon: Iconsax.sms,
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [
                          AutofillHints.username,
                          AutofillHints.email,
                        ],
                        errorText: _emailError,
                        onChanged: (_) {
                          if (_emailError != null || _serverError != null) {
                            setState(() {
                              _emailError = null;
                              _serverError = null;
                            });
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: 18),
                    AnimatedEntry(
                      index: 2,
                      child: AuthField(
                        label: 'Password',
                        hint: 'Enter your password',
                        icon: Iconsax.lock,
                        controller: _passwordController,
                        obscureText: true,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        errorText: _passwordError,
                        onChanged: (_) {
                          if (_passwordError != null || _serverError != null) {
                            setState(() {
                              _passwordError = null;
                              _serverError = null;
                            });
                          }
                        },
                        onSubmitted: (_) => _handleSignIn(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AnimatedEntry(
                index: 3,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: CustomTextButton(
                    label: 'Forgot password?',
                    onPressed: () {
                      Navigator.of(context).pushNamed('/forgot-password');
                    },
                    color: FinLabColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              AnimatedEntry(
                index: 4,
                child: PrimaryButton(
                  label: 'Sign In to FinLab',
                  icon: Iconsax.login,
                  isLoading: _isSubmitting,
                  onPressed: _handleSignIn,
                ),
              ),
              const SizedBox(height: 24),
              const AnimatedEntry(
                index: 5,
                child: OrText(),
              ),
              const SizedBox(height: 20),
              AnimatedEntry(
                index: 6,
                child: GoogleSocialButton(onPressed: _handleGoogleSignIn),
              ),
              const SizedBox(height: 32),
              AnimatedEntry(
                index: 7,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Don't have a FinLab account? ",
                      style: FinLabText.regular13.copyWith(
                        color: FinLabColors.textTertiary,
                      ),
                    ),
                    CustomTextButton(
                      label: 'Sign Up',
                      onPressed: () {
                        Navigator.of(context).pushNamed('/register');
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
