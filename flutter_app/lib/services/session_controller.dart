import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/finlab_models.dart';
import 'api_client.dart';
import 'finance_service.dart';

/// Holds authenticated user session, encrypted tokens, and shared API services.
class SessionController extends ChangeNotifier {
  SessionController({
    ApiClient? apiClient,
    FlutterSecureStorage? secureStorage,
  })  : apiClient = apiClient ?? ApiClient(),
        _secureStorage = secureStorage ?? const FlutterSecureStorage() {
    this.apiClient.onTokensRefreshed = _persistRefreshedTokens;
    this.apiClient.onSessionExpired = clearSession;
    finance = FinanceService(this.apiClient);
  }

  static const _googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue:
        '262485697785-5nn9kh79ti9qp2v9hvutle4q42ourip7.apps.googleusercontent.com',
  );

  static const _tokenKey = 'finlab_access_token';
  static const _refreshKey = 'finlab_refresh_cookie';
  static const _userKey = 'finlab_user_json';
  static const _baseUrlKey = 'finlab_api_base_url';

  final ApiClient apiClient;
  final FlutterSecureStorage _secureStorage;
  late final FinanceService finance;

  FinLabUser? _user;
  bool _initialized = false;
  bool _googleInitialized = false;
  int _unreadNotifications = 0;

  FinLabUser? get user => _user;
  bool get isAuthenticated =>
      _user != null &&
      apiClient.accessToken != null &&
      apiClient.accessToken!.isNotEmpty;
  bool get initialized => _initialized;
  String get baseUrl => apiClient.baseUrl;
  int get unreadNotifications => _unreadNotifications;

  void setUnreadNotifications(int count) {
    if (_unreadNotifications != count) {
      _unreadNotifications = count;
      notifyListeners();
    }
  }

  /// Restores saved session from encrypted storage and cleans up any legacy plaintext keys.
  Future<void> restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Enforce production HTTPS base URL in release builds; allow override only in debug.
      if (kDebugMode) {
        final savedUrl = prefs.getString(_baseUrlKey);
        if (savedUrl != null && savedUrl.isNotEmpty) {
          apiClient.setBaseUrl(savedUrl);
        }
      } else {
        await prefs.remove(_baseUrlKey);
      }

      // Migrate any legacy plaintext auth keys into encrypted storage, then wipe plaintext.
      final legacyToken = prefs.getString(_tokenKey);
      final legacyRefresh = prefs.getString(_refreshKey);
      final legacyUser = prefs.getString(_userKey);
      if (legacyToken != null || legacyRefresh != null || legacyUser != null) {
        if (legacyToken != null && legacyToken.isNotEmpty) {
          await _secureStorage.write(key: _tokenKey, value: legacyToken);
        }
        if (legacyRefresh != null && legacyRefresh.isNotEmpty) {
          await _secureStorage.write(key: _refreshKey, value: legacyRefresh);
        }
        if (legacyUser != null && legacyUser.isNotEmpty) {
          await _secureStorage.write(key: _userKey, value: legacyUser);
        }
        await prefs.remove(_tokenKey);
        await prefs.remove(_refreshKey);
        await prefs.remove(_userKey);
      }

      final token = await _secureStorage.read(key: _tokenKey);
      final refresh = await _secureStorage.read(key: _refreshKey);
      final userJson = await _secureStorage.read(key: _userKey);

      if (token != null && token.isNotEmpty && userJson != null) {
        apiClient.accessToken = token;
        apiClient.refreshCookie = refresh;
        _user = FinLabUser.fromJson(
          jsonDecode(userJson) as Map<String, dynamic>,
        );
      }
    } catch (_) {
      // Ignore corrupt cached storage and start unauthenticated.
    } finally {
      _initialized = true;
      notifyListeners();
    }
  }

  Future<void> updateServerUrl(String url) async {
    if (!kDebugMode) return;
    apiClient.setBaseUrl(url);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, apiClient.baseUrl);
    notifyListeners();
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    final res = await apiClient.post(
      '/auth/login',
      body: {
        'email': email.trim().toLowerCase(),
        'password': password,
      },
    );
    await _persistAuthResponse(res);
  }

  Future<void> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    final res = await apiClient.post(
      '/auth/register',
      body: {
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
      },
    );
    await _persistAuthResponse(res);
  }

  Future<void> loginWithGoogle(String idToken) async {
    final res = await apiClient.post(
      '/auth/google',
      body: {'idToken': idToken},
    );
    await _persistAuthResponse(res);
  }

  /// Runs interactive Google Sign-In and exchanges the ID token with `/api/auth/google`.
  /// Returns `false` if the user canceled the prompt, or `true` on success.
  Future<bool> signInWithGoogleInteractive() async {
    if (!_googleInitialized) {
      await GoogleSignIn.instance.initialize(
        serverClientId: _googleServerClientId,
      );
      _googleInitialized = true;
    }

    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const ApiException(
          'Google did not return an ID token. Check Android OAuth client & SHA-1 configuration.',
        );
      }
      await loginWithGoogle(idToken);
      return true;
    } on GoogleSignInException catch (e) {
      if (kDebugMode) {
        debugPrint(
          '[FinLab GoogleSignIn] code=${e.code.name}, description=${e.description}, details=${e.details}',
        );
      }
      if (e.code == GoogleSignInExceptionCode.canceled) {
        final desc = e.description ?? '';
        if (desc.isNotEmpty) {
          throw ApiException(
            'Google sign-in canceled or blocked by Credential Manager ($desc). Check Test Users & Android SHA-1 in Google Cloud Console.',
          );
        }
        return false;
      }
      throw ApiException(
        e.description?.isNotEmpty == true
            ? e.description!
            : 'Google sign-in failed (${e.code.name}). Ensure Android OAuth Client ID, Test Users & SHA-1 are configured.',
      );
    }
  }

  Future<String> forgotPassword(String email) async {
    final res = await apiClient.post(
      '/auth/forgot-password',
      body: {'email': email.trim().toLowerCase()},
    );
    return (res['message'] ??
            'If an account exists with that email, a password reset link has been sent.')
        .toString();
  }

  Future<void> refreshProfile() async {
    final res = await apiClient.get('/auth/me');
    final data = res['data'];
    if (data is Map<String, dynamic>) {
      final rawUser = data['user'] is Map<String, dynamic>
          ? data['user'] as Map<String, dynamic>
          : data;
      _user = FinLabUser.fromJson(rawUser);
      await _saveUserToStorage();
      notifyListeners();
    }
  }

  void updateLocalUser(FinLabUser updated) {
    _user = updated;
    unawaited(_saveUserToStorage());
    notifyListeners();
  }

  Future<void> deleteAccount() async {
    await finance.deleteAccount();
    if (_googleInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    await clearSession();
  }

  Future<void> logout() async {
    try {
      await apiClient.post('/auth/logout');
    } catch (_) {
      // Clear local session even if server is unreachable.
    }
    if (_googleInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    await clearSession();
  }

  Future<void> clearSession() async {
    apiClient.accessToken = null;
    apiClient.refreshCookie = null;
    _user = null;
    _unreadNotifications = 0;

    try {
      await _secureStorage.delete(key: _tokenKey);
      await _secureStorage.delete(key: _refreshKey);
      await _secureStorage.delete(key: _userKey);
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
      await prefs.remove(_refreshKey);
      await prefs.remove(_userKey);
    } catch (_) {
      // Ignore storage errors on teardown.
    }
    notifyListeners();
  }

  Future<void> _persistAuthResponse(Map<String, dynamic> res) async {
    final data = (res['data'] as Map<String, dynamic>?) ?? const {};
    final token = data['accessToken']?.toString();
    final userMap = data['user'] as Map<String, dynamic>?;

    if (token == null || token.isEmpty || userMap == null) {
      throw const ApiException('Unexpected authentication response from server.');
    }

    apiClient.accessToken = token;
    _user = FinLabUser.fromJson(userMap);

    await _secureStorage.write(key: _tokenKey, value: token);
    if (apiClient.refreshCookie != null) {
      await _secureStorage.write(
        key: _refreshKey,
        value: apiClient.refreshCookie!,
      );
    }
    await _secureStorage.write(
      key: _userKey,
      value: jsonEncode(_user!.toJson()),
    );
    notifyListeners();
  }

  Future<void> _persistRefreshedTokens(
    String accessToken,
    String? refreshCookie,
  ) async {
    try {
      await _secureStorage.write(key: _tokenKey, value: accessToken);
      if (refreshCookie != null && refreshCookie.isNotEmpty) {
        await _secureStorage.write(key: _refreshKey, value: refreshCookie);
      }
    } catch (_) {
      // Keep in-memory tokens active even if secure storage write fails.
    }
  }

  Future<void> _saveUserToStorage() async {
    if (_user == null) return;
    try {
      await _secureStorage.write(
        key: _userKey,
        value: jsonEncode(_user!.toJson()),
      );
    } catch (_) {
      // Ignore background storage failure.
    }
  }
}

void unawaited(Future<void> future) {}

/// Provides [SessionController] across the widget tree without external state packages.
class FinLabScope extends InheritedNotifier<SessionController> {
  const FinLabScope({
    super.key,
    required SessionController controller,
    required super.child,
  }) : super(notifier: controller);

  static SessionController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<FinLabScope>();
    assert(scope != null, 'No FinLabScope found in widget tree');
    return scope!.notifier!;
  }
}
