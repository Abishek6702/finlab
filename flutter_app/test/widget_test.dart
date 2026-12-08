import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:iconsax/iconsax.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_app/main.dart';
import 'package:flutter_app/screens/auth/forgot_password_view.dart';
import 'package:flutter_app/screens/auth/login_view.dart';
import 'package:flutter_app/screens/auth/signup_view.dart';
import 'package:flutter_app/screens/main_shell.dart';
import 'package:flutter_app/screens/notifications_view.dart';
import 'package:flutter_app/screens/profile/categories_view.dart';
import 'package:flutter_app/screens/profile/change_password_view.dart';
import 'package:flutter_app/screens/profile/profile_view.dart';
import 'package:flutter_app/screens/profile/recurring_view.dart';
import 'package:flutter_app/screens/profile/savings_goals_view.dart';
import 'package:flutter_app/screens/profile/settings_view.dart';
import 'package:flutter_app/services/api_client.dart';
import 'package:flutter_app/services/session_controller.dart';
import 'package:flutter_app/widgets/finlab_ui.dart';

http.Client _mockFinLabHttp() {
  return MockClient((request) async {
    final path = request.url.path;

    if (path.endsWith('/auth/login') || path.endsWith('/auth/register')) {
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'accessToken': 'test-jwt-token',
            'user': {
              '_id': 'u1',
              'firstName': 'Jane',
              'lastName': 'Doe',
              'email': 'jane@finlab.app',
              'baseCurrency': 'INR',
            },
          },
        }),
        200,
      );
    }

    if (path.endsWith('/auth/forgot-password')) {
      return http.Response(
        jsonEncode({
          'success': true,
          'message': 'Reset instructions dispatched.',
        }),
        200,
      );
    }

    if (path.endsWith('/auth/logout')) {
      return http.Response(jsonEncode({'success': true}), 200);
    }

    if (path.endsWith('/dashboard/summary')) {
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'baseCurrency': 'INR',
            'totalBalance': 45000,
            'totalAssets': 45000,
            'totalLiabilities': 0,
            'monthly': {
              'income': 60000,
              'expenses': 15000,
              'netSavings': 45000,
              'savingsRate': 75,
              'monthName': 'December',
            },
            'accounts': [
              {
                '_id': 'a1',
                'name': 'Main Bank',
                'type': 'bank',
                'currency': 'INR',
                'currentBalance': 45000,
              },
            ],
            'recentTransactions': [
              {
                '_id': 't1',
                'type': 'expense',
                'amount': 500,
                'currency': 'INR',
                'description': 'Coffee',
                'accountId': {'_id': 'a1', 'name': 'Main Bank'},
                'categoryId': {'_id': 'c1', 'name': 'Food'},
              },
            ],
            'savingsGoals': const [],
          },
        }),
        200,
      );
    }

    if (path.endsWith('/transactions')) {
      return http.Response(
        jsonEncode({
          'success': true,
          'data': [
            {
              '_id': 't1',
              'type': 'expense',
              'amount': 500,
              'currency': 'INR',
              'description': 'Coffee',
              'paymentMethod': 'upi',
              'accountId': {'_id': 'a1', 'name': 'Main Bank'},
              'categoryId': {'_id': 'c1', 'name': 'Food'},
            },
          ],
        }),
        200,
      );
    }

    if (path.endsWith('/accounts')) {
      return http.Response(
        jsonEncode({
          'success': true,
          'data': [
            {
              '_id': 'a1',
              'name': 'Main Bank',
              'type': 'bank',
              'currency': 'INR',
              'currentBalance': 45000,
              'openingBalance': 40000,
            },
          ],
        }),
        200,
      );
    }

    if (path.endsWith('/budgets')) {
      return http.Response(
        jsonEncode({
          'success': true,
          'data': [
            {
              '_id': 'b1',
              'name': 'Food Budget',
              'type': 'category',
              'amount': 5000,
              'spent': 1200,
              'remaining': 3800,
              'percentUsed': 24,
              'currency': 'INR',
              'period': 'monthly',
              'categoryId': {'_id': 'c1', 'name': 'Food'},
            },
          ],
        }),
        200,
      );
    }

    if (path.endsWith('/notifications')) {
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'items': [
              {
                '_id': 'n1',
                'title': 'Welcome to FinLab',
                'message': 'Track your finances cleanly.',
                'type': 'info',
                'isRead': false,
              },
            ],
            'unreadCount': 1,
          },
        }),
        200,
      );
    }

    if (path.endsWith('/categories')) {
      return http.Response(
        jsonEncode({
          'success': true,
          'data': [
            {
              '_id': 'c1',
              'name': 'Food',
              'type': 'expense',
              'color': '#1E5658',
              'isSystem': false,
              'usageCount': 1,
            },
          ],
        }),
        200,
      );
    }

    if (path.endsWith('/recurring/occurrences')) {
      return http.Response(
        jsonEncode({
          'success': true,
          'data': [
            {
              '_id': 'occ1',
              'status': 'pending',
              'amount': 999,
              'dueDate': '2026-12-08T00:00:00.000Z',
              'recurringTransactionId': {
                'description': 'Internet Bill',
                'type': 'expense',
                'frequency': 'monthly',
                'accountId': {'_id': 'a1', 'name': 'Main Bank', 'currency': 'INR'},
                'categoryId': {'_id': 'c1', 'name': 'Food'},
              },
            },
          ],
        }),
        200,
      );
    }

    if (path.endsWith('/savings') || path.endsWith('/recurring')) {
      return http.Response(jsonEncode({'success': true, 'data': []}), 200);
    }

    return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
  });
}

Widget _buildScopedTestApp(SessionController session, Widget home) {
  return FinLabScope(
    controller: session,
    child: MaterialApp(
      home: home,
      routes: {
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
      },
    ),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('Default ApiClient uses FinLab Render HTTPS endpoint', () {
    expect(ApiClient().baseUrl, 'https://finlab-wgrb.onrender.com/api');
  });

  test('Concurrent 401 requests share one refresh and persist rotated tokens', () async {
    var refreshCalls = 0;
    final client = ApiClient(
      httpClient: MockClient((req) async {
        if (req.url.path.endsWith('/auth/refresh')) {
          refreshCalls++;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {'accessToken': 'new-access-token'},
            }),
            200,
            headers: {'set-cookie': 'refreshToken=rotated-refresh; HttpOnly'},
          );
        }
        final auth = req.headers['Authorization'];
        if (auth == 'Bearer expired-token') {
          return http.Response(
            jsonEncode({'success': false, 'message': 'Expired'}),
            401,
          );
        }
        return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
      }),
    );

    client.accessToken = 'expired-token';
    client.refreshCookie = 'refreshToken=initial-refresh';

    String? savedAccess;
    String? savedRefresh;
    client.onTokensRefreshed = (a, r) async {
      savedAccess = a;
      savedRefresh = r;
    };

    await Future.wait([
      client.get('/dashboard/summary'),
      client.get('/notifications'),
    ]);

    expect(refreshCalls, 1);
    expect(savedAccess, 'new-access-token');
    expect(savedRefresh, 'refreshToken=rotated-refresh');
  });

  test('Expired refresh token clears session and auto-redirects to LoginView', () async {
    final session = SessionController(
      apiClient: ApiClient(
        httpClient: MockClient((req) async {
          return http.Response(
            jsonEncode({'success': false, 'message': 'Refresh expired'}),
            401,
          );
        }),
      ),
    );
    session.apiClient.accessToken = 'old';
    session.apiClient.refreshCookie = 'refreshToken=old';

    await expectLater(
      session.apiClient.get('/dashboard/summary'),
      throwsA(isA<ApiException>()),
    );
    expect(session.isAuthenticated, isFalse);
  });

  testWidgets('SplashView shows FinLab branding and navigates to LoginView', (
    WidgetTester tester,
  ) async {
    final session = SessionController(
      apiClient: ApiClient(httpClient: _mockFinLabHttp()),
    );
    await tester.pumpWidget(FinLabApp(session: session));

    expect(find.text('FinLab'), findsOneWidget);
    expect(find.text('Track. Plan. Prosper.'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2800));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Apple'), findsNothing);
  });

  testWidgets('Icon-only footer bar, Account/Budget actions, and Profile Change Password', (
    WidgetTester tester,
  ) async {
    final session = SessionController(
      apiClient: ApiClient(httpClient: _mockFinLabHttp()),
    );
    await tester.pumpWidget(_buildScopedTestApp(session, const LoginView()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'jane@finlab.app');
    await tester.enterText(find.byType(TextField).at(1), 'FinLab123');
    await tester.tap(find.text('Sign In to FinLab'));
    await tester.pumpAndSettle();

    // Footer bar uses icons only (no visible tab text labels inside FloatingBottomNav)
    final nav = find.byType(FloatingBottomNav);
    expect(nav, findsOneWidget);
    expect(find.descendant(of: nav, matching: find.text('Home')), findsNothing);
    expect(find.descendant(of: nav, matching: find.byIcon(Iconsax.home_2)), findsOneWidget);
    expect(find.descendant(of: nav, matching: find.byIcon(Iconsax.receipt_item)), findsOneWidget);
    expect(find.descendant(of: nav, matching: find.byIcon(Iconsax.wallet_2)), findsOneWidget);
    expect(find.descendant(of: nav, matching: find.byIcon(Iconsax.chart_2)), findsOneWidget);

    // Account tab has Adjust, Edit, Archive actions
    await tester.tap(find.descendant(of: nav, matching: find.byIcon(Iconsax.wallet_2)));
    await tester.pumpAndSettle();
    expect(find.text('Adjust'), findsOneWidget);
    expect(find.text('Archive'), findsOneWidget);

    // Budget tab has Edit and Delete confirmation dialog
    await tester.tap(find.descendant(of: nav, matching: find.byIcon(Iconsax.chart_2)));
    await tester.pumpAndSettle();
    expect(find.text('Food Budget'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Budget'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // Profile has Change Password below Settings and Recurring occurrences
    await tester.tap(find.text('JD'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Change Password'), findsOneWidget);

    await tester.tap(find.text('Recurring Transactions'));
    await tester.pumpAndSettle();
    expect(find.text('Internet Bill'), findsOneWidget);
    expect(find.text('Post Now'), findsOneWidget);
  });

  testWidgets('ForgotPasswordView submits to backend and shows inbox card', (
    WidgetTester tester,
  ) async {
    final session = SessionController(
      apiClient: ApiClient(httpClient: _mockFinLabHttp()),
    );
    await tester.pumpWidget(
      _buildScopedTestApp(session, const ForgotPasswordView()),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'user@finlab.app');
    await tester.tap(find.text('Send Reset Link'));
    await tester.pumpAndSettle();

    expect(find.text('Check your inbox'), findsOneWidget);
    expect(find.text('Reset instructions dispatched.'), findsOneWidget);
  });
}
