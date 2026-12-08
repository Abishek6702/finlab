import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Error thrown when a FinLab backend request fails.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.code});

  final String message;
  final int? statusCode;
  final String? code;

  @override
  String toString() => message;
}

/// Lightweight REST client for the FinLab Express API (`server/`).
class ApiClient {
  ApiClient({
    http.Client? httpClient,
    String? baseUrl,
  })  : _http = httpClient ?? http.Client(),
        baseUrl = _normalizeBaseUrl(
          baseUrl ??
              const String.fromEnvironment(
                'API_BASE_URL',
                defaultValue: defaultProductionUrl,
              ),
        );

  static const defaultProductionUrl = 'https://finlab-wgrb.onrender.com/api';

  final http.Client _http;
  String baseUrl;
  String? accessToken;
  String? refreshCookie;
  Future<void> Function(String accessToken, String? refreshCookie)?
      onTokensRefreshed;
  Future<void> Function()? onSessionExpired;
  Future<bool>? _refreshInFlight;

  static String _normalizeBaseUrl(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isEmpty) return defaultProductionUrl;
    final uri = Uri.tryParse(trimmed);
    if (!kDebugMode && (uri == null || uri.scheme.toLowerCase() != 'https')) {
      return defaultProductionUrl;
    }
    return trimmed.endsWith('/api') ? trimmed : '$trimmed/api';
  }

  void setBaseUrl(String url) {
    baseUrl = _normalizeBaseUrl(url);
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
  }) =>
      _request('GET', path, query: query);

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) =>
      _request('POST', path, body: body);

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
  }) =>
      _request('PUT', path, body: body);

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
  }) =>
      _request('PATCH', path, body: body);

  Future<Map<String, dynamic>> delete(String path) =>
      _request('DELETE', path);

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
    bool allowRefresh = true,
  }) async {
    final uri = Uri.parse('$baseUrl$path').replace(
      queryParameters: query == null || query.isEmpty ? null : query,
    );

    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (accessToken != null && accessToken!.isNotEmpty)
        'Authorization': 'Bearer $accessToken',
      if (path.startsWith('/auth') &&
          refreshCookie != null &&
          refreshCookie!.isNotEmpty)
        'Cookie': refreshCookie!,
    };

    late http.Response response;
    try {
      final encoded = body != null ? jsonEncode(body) : null;
      response = await switch (method) {
        'GET' => _http.get(uri, headers: headers),
        'POST' => _http.post(uri, headers: headers, body: encoded),
        'PUT' => _http.put(uri, headers: headers, body: encoded),
        'PATCH' => _http.patch(uri, headers: headers, body: encoded),
        'DELETE' => _http.delete(uri, headers: headers, body: encoded),
        _ => throw ApiException('Unsupported HTTP method $method'),
      }
          .timeout(const Duration(seconds: 25));
    } on TimeoutException {
      throw ApiException(
        'Server timed out at $baseUrl. Make sure the FinLab server is running.',
      );
    } on SocketException {
      throw ApiException(
        'Cannot reach FinLab server at $baseUrl. Check server & USB adb reverse or Server URL in Settings.',
      );
    } on http.ClientException catch (e) {
      throw ApiException('Network error: ${e.message}');
    }

    _captureRefreshCookie(response.headers['set-cookie']);

    Map<String, dynamic> decoded;
    try {
      final raw = response.body.trim();
      decoded = raw.isEmpty
          ? <String, dynamic>{}
          : (jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      decoded = <String, dynamic>{'message': response.body};
    }

    if (response.statusCode == 401 &&
        allowRefresh &&
        path != '/auth/refresh' &&
        path != '/auth/login' &&
        path != '/auth/register' &&
        path != '/auth/google') {
      if (refreshCookie != null && refreshCookie!.isNotEmpty) {
        final refreshed = await _tryRefreshToken();
        if (refreshed) {
          return _request(
            method,
            path,
            query: query,
            body: body,
            allowRefresh: false,
          );
        }
      }
      await onSessionExpired?.call();
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message =
          (decoded['message'] ?? 'Request failed (${response.statusCode})')
              .toString();
      throw ApiException(
        message,
        statusCode: response.statusCode,
        code: decoded['code']?.toString(),
      );
    }

    return decoded;
  }

  void _captureRefreshCookie(String? setCookieHeader) {
    if (setCookieHeader == null || setCookieHeader.isEmpty) return;
    final match = RegExp(r'refreshToken=([^;]+)').firstMatch(setCookieHeader);
    if (match != null) {
      final value = match.group(0);
      if (value != null && !value.endsWith('=')) {
        refreshCookie = value;
      }
    }
  }

  Future<bool> _tryRefreshToken() {
    final inFlight = _refreshInFlight;
    if (inFlight != null) return inFlight;

    final future = _performRefresh();
    _refreshInFlight = future;
    future.whenComplete(() {
      if (identical(_refreshInFlight, future)) {
        _refreshInFlight = null;
      }
    });
    return future;
  }

  Future<bool> _performRefresh() async {
    try {
      final res = await _request(
        'POST',
        '/auth/refresh',
        allowRefresh: false,
      );
      final data = res['data'];
      if (data is Map<String, dynamic> && data['accessToken'] != null) {
        accessToken = data['accessToken'].toString();
        await onTokensRefreshed?.call(accessToken!, refreshCookie);
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}
