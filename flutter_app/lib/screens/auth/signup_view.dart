import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../services/api_client.dart';
import '../../services/session_controller.dart';
import '../../theme/finlab_theme.dart';
import '../../widgets/auth_widgets.dart';

/// FinLab registration screen connected to `/api/auth/register`.
class SignupView extends StatefulWidget {
  const SignupView({super.key});

  @override
  State<SignupView> createState() => _SignupViewState();
}

class _SignupViewState extends State<SignupView> {
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String? _firstNameError;
  String? _lastNameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmPasswordError;
  String? _serverError;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignUp() async {
    final firstErr =
        AuthValidators.requiredField(_firstNameController.text, 'First name');
    final lastErr =
        AuthValidators.requiredField(_lastNameController.text, 'Last name');
    final emailErr = AuthValidators.email(_emailController.text);
    final passErr = AuthValidators.strongPassword(_passwordController.text);
    final confirmErr = AuthValidators.confirmPassword(
      _confirmPasswordController.text,
      _passwordController.text,
    );

    setState(() {
      _firstNameError = firstErr;
      _lastNameError = lastErr;
      _emailError = emailErr;
      _passwordError = passErr;
      _confirmPasswordError = confirmErr;
      _serverError = null;
    });

    if (firstErr != null ||
        lastErr != null ||
        emailErr != null ||
        passErr != null ||
        confirmErr != null ||
        _isSubmitting) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    try {
      await FinLabScope.of(context).register(
        firstName: _firstNameController.text,
        lastName: _lastNameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/dashboard', (_) => false);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _serverError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _serverError = 'Registration failed. Please try again.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _handleGoogleSignUp() async {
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
      setState(() => _serverError = 'Google sign-up failed: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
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
              const SizedBox(height: 20),
              AnimatedEntry(
                index: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FinLabBrandBadge(icon: Iconsax.user_add),
                    const SizedBox(height: 20),
                    Text(
                      'Create your free account',
                      style: FinLabText.bold24.copyWith(
                        color: FinLabColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Start managing your money with clarity.',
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
              AnimatedEntry(
                index: 2,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AuthField(
                        label: 'First Name',
                        hint: 'John',
                        icon: Iconsax.user,
                        controller: _firstNameController,
                        textInputAction: TextInputAction.next,
                        errorText: _firstNameError,
                        onChanged: (_) {
                          if (_firstNameError != null) {
                            setState(() => _firstNameError = null);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AuthField(
                        label: 'Last Name',
                        hint: 'Doe',
                        icon: Iconsax.user,
                        controller: _lastNameController,
                        textInputAction: TextInputAction.next,
                        errorText: _lastNameError,
                        onChanged: (_) {
                          if (_lastNameError != null) {
                            setState(() => _lastNameError = null);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AnimatedEntry(
                index: 3,
                child: AuthField(
                  label: 'Email',
                  hint: 'john@example.com',
                  icon: Iconsax.sms,
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  errorText: _emailError,
                  onChanged: (_) {
                    if (_emailError != null) {
                      setState(() => _emailError = null);
                    }
                  },
                ),
              ),
              const SizedBox(height: 16),
              AnimatedEntry(
                index: 4,
                child: AuthField(
                  label: 'Password',
                  hint: 'Min. 8 chars, upper, lower & digit',
                  icon: Iconsax.lock,
                  controller: _passwordController,
                  obscureText: true,
                  textInputAction: TextInputAction.next,
                  errorText: _passwordError,
                  onChanged: (_) {
                    if (_passwordError != null) {
                      setState(() => _passwordError = null);
                    }
                  },
                ),
              ),
              const SizedBox(height: 16),
              AnimatedEntry(
                index: 5,
                child: AuthField(
                  label: 'Confirm Password',
                  hint: 'Repeat password',
                  icon: Iconsax.lock,
                  controller: _confirmPasswordController,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  errorText: _confirmPasswordError,
                  onChanged: (_) {
                    if (_confirmPasswordError != null) {
                      setState(() => _confirmPasswordError = null);
                    }
                  },
                  onSubmitted: (_) => _handleSignUp(),
                ),
              ),
              const SizedBox(height: 24),
              AnimatedEntry(
                index: 6,
                child: PrimaryButton(
                  label: 'Create Free Account',
                  icon: Iconsax.user_add,
                  isLoading: _isSubmitting,
                  onPressed: _handleSignUp,
                ),
              ),
              const SizedBox(height: 24),
              const AnimatedEntry(
                index: 7,
                child: OrText(),
              ),
              const SizedBox(height: 20),
              AnimatedEntry(
                index: 8,
                child: GoogleSocialButton(onPressed: _handleGoogleSignUp),
              ),
              const SizedBox(height: 28),
              AnimatedEntry(
                index: 9,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Already have a FinLab account? ',
                      style: FinLabText.regular13.copyWith(
                        color: FinLabColors.textTertiary,
                      ),
                    ),
                    CustomTextButton(
                      label: 'Sign In',
                      onPressed: () => Navigator.of(context).pop(),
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
