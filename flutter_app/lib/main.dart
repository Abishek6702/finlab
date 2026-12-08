import 'package:flutter/material.dart';

import 'screens/auth/forgot_password_view.dart';
import 'screens/auth/login_view.dart';
import 'screens/auth/signup_view.dart';
import 'screens/main_shell.dart';
import 'screens/notifications_view.dart';
import 'screens/onboarding_view.dart';
import 'screens/profile/categories_view.dart';
import 'screens/profile/change_password_view.dart';
import 'screens/profile/profile_view.dart';
import 'screens/profile/recurring_view.dart';
import 'screens/profile/savings_goals_view.dart';
import 'screens/profile/settings_view.dart';
import 'screens/splash_view.dart';
import 'services/session_controller.dart';
import 'theme/finlab_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FinLabApp());
}

/// Root widget for the FinLab Flutter application.
class FinLabApp extends StatefulWidget {
  const FinLabApp({super.key, SessionController? session}) : _session = session;

  final SessionController? _session;

  @override
  State<FinLabApp> createState() => _FinLabAppState();
}

class _FinLabAppState extends State<FinLabApp> {
  late final SessionController _session =
      widget._session ?? SessionController();

  @override
  void dispose() {
    if (widget._session == null) {
      _session.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FinLabScope(
      controller: _session,
      child: MaterialApp(
        title: 'FinLab',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: FinLabColors.primary,
            primary: FinLabColors.primary,
            surface: FinLabColors.card,
          ),
          scaffoldBackgroundColor: FinLabColors.background,
          useMaterial3: true,
        ),
        initialRoute: '/',
        routes: {
          '/': (_) => const SplashView(),
          '/login': (_) => const LoginView(),
          '/register': (_) => const SignupView(),
          '/forgot-password': (_) => const ForgotPasswordView(),
          '/dashboard': (_) => const MainShell(),
          '/notifications': (_) => const NotificationsView(),
          '/profile': (_) => const ProfileView(),
          '/categories': (_) => const CategoriesView(),
          '/savings-goals': (_) => const SavingsGoalsView(),
          '/recurring': (_) => const RecurringView(),
          '/settings': (_) => const SettingsView(),
          '/change-password': (_) => const ChangePasswordView(),
          '/onboarding': (_) => const OnboardingView(),
        },
      ),
    );
  }
}
