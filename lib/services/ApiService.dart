import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../utils/app_constants.dart';

// ── Exceptions ────────────────────────────────────────────────────────────────

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  /// 422 validation errors by field: {"email": ["..."]}.
  final Map<String, List<String>> errors;

  /// 429 reason, e.g. "phone_limit" or "daily_limit".
  final String? reason;

  ApiException(this.message,
      {this.statusCode, this.errors = const {}, this.reason});

  /// First error for [field], or null.
  String? fieldError(String field) {
    final list = errors[field];
    return list == null || list.isEmpty ? null : list.first;
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class UnauthorizedException extends ApiException {
  UnauthorizedException()
      : super('Session expired. Please log in again.', statusCode: 401);
}

class NoInternetException extends ApiException {
  NoInternetException()
      : super('No internet connection. Please check your network.',
            statusCode: 0);
}

class ServerException extends ApiException {
  ServerException()
      : super('Server error. Please try again later.', statusCode: 500);
}

// ── Service ───────────────────────────────────────────────────────────────────

class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  final _storage = const FlutterSecureStorage();

  /// Called when the server rejects a token we sent (401) — the session
  /// listens and signs the customer out locally.
  static void Function()? onUnauthorized;

  /// Stands in for the network in tests.
  @visibleForTesting
  static http.Client? testClient;

  static const Duration _timeout = Duration(seconds: 30);

  // ── HTTP client ───────────────────────────────────────────
  // In debug: bypass SSL (for local/staging servers with self-signed certs)
  // In release: strict SSL — never bypass in production
  http.Client _createClient() {
    if (testClient != null) return testClient!;
    if (kDebugMode) {
      final httpClient = HttpClient()
        ..badCertificateCallback =
            (X509Certificate cert, String host, int port) {
          debugPrint('[API] SSL bypass for: $host');
          return true;
        };
      return IOClient(httpClient);
    }
    return http.Client();
  }

  /// A path under the customer API ('/orders'), or a full URL for the few
  /// routes outside it (e.g. broadcasting auth under /api/v1).
  Uri _url(String path) => Uri.parse(
      path.startsWith('http') ? path : '${AppConstants.baseUrl}$path');

  // ── Build headers ─────────────────────────────────────────
  Future<Map<String, String>> _buildHeaders({bool auth = true}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    // Only a real sign-in token is ever sent; guests send none. A dummy
    // token would get a 401, and that would sign the customer out.
    if (auth) {
      final token = await _storage.read(key: AppConstants.tokenKey);
      if (token != null &&
          token.isNotEmpty &&
          !token.startsWith(AppConstants.mockTokenPrefix)) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  // ── GET ───────────────────────────────────────────────────
  Future<dynamic> get(String path, {bool auth = true}) async {
    final headers = await _buildHeaders(auth: auth);
    final url = _url(path);

    debugPrint('[API] GET $url');

    return _execute(
      sentToken: headers.containsKey('Authorization'),
      () => _createClient().get(url, headers: headers).timeout(_timeout),
    );
  }

  // ── POST ──────────────────────────────────────────────────
  Future<dynamic> post(
    String path,
    Map<String, dynamic> body, {
    bool auth = true,
    Map<String, String>? headers,
  }) async {
    final requestHeaders = await _buildHeaders(auth: auth);
    if (headers != null) requestHeaders.addAll(headers);
    final url = _url(path);

    // Never log sign-in bodies — they carry tokens and the device id.
    debugPrint(path.startsWith('/auth')
        ? '[API] POST $url'
        : '[API] POST $url body: $body');

    return _execute(
      sentToken: requestHeaders.containsKey('Authorization'),
      () => _createClient()
          .post(url, headers: requestHeaders, body: jsonEncode(body))
          .timeout(_timeout),
    );
  }

  // ── PUT ───────────────────────────────────────────────────
  Future<dynamic> put(
    String path,
    Map<String, dynamic> body, {
    bool auth = true,
  }) async {
    final headers = await _buildHeaders(auth: auth);
    final url = _url(path);

    debugPrint('[API] PUT $url');

    return _execute(
      sentToken: headers.containsKey('Authorization'),
      () => _createClient()
          .put(url, headers: headers, body: jsonEncode(body))
          .timeout(_timeout),
    );
  }

  // ── PATCH ─────────────────────────────────────────────────
  Future<dynamic> patch(
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final headers = await _buildHeaders();
    final url = _url(path);

    debugPrint('[API] PATCH $url');

    return _execute(
      sentToken: headers.containsKey('Authorization'),
      () => _createClient()
          .patch(
            url,
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(_timeout),
    );
  }

  // ── Photo upload ──────────────────────────────────────────
  /// POSTs the file at [filePath] as the form field [field].
  Future<dynamic> upload(String path, String field, String filePath) async {
    final headers = await _buildHeaders()
      ..remove('Content-Type'); // the form sets its own
    final url = _url(path);
    debugPrint('[API] UPLOAD $url');
    final file = await http.MultipartFile.fromPath(field, filePath);

    return _execute(
      sentToken: headers.containsKey('Authorization'),
      () async {
        final request = http.MultipartRequest('POST', url)
          ..headers.addAll(headers)
          ..files.add(file);
        final sent = await _createClient()
            .send(request)
            .timeout(const Duration(seconds: 90));
        return http.Response.fromStream(sent);
      },
    );
  }

  // ── DELETE ────────────────────────────────────────────────
  Future<dynamic> delete(String path, [Map<String, dynamic>? body]) async {
    final headers = await _buildHeaders();
    final url = _url(path);

    debugPrint('[API] DELETE $url');

    return _execute(
      sentToken: headers.containsKey('Authorization'),
      () => _createClient()
          .delete(url,
              headers: headers, body: body != null ? jsonEncode(body) : null)
          .timeout(_timeout),
    );
  }

  // ── Response handler ──────────────────────────────────────
  Future<dynamic> _execute(
    Future<http.Response> Function() request, {
    bool sentToken = false,
  }) async {
    try {
      final response = await request();

      debugPrint('[API] ${response.statusCode} ${response.request?.url}');

      // Parse body
      final body = _parseBody(response.body);

      switch (response.statusCode) {
        case >= 200 && < 300:
          return body;

        case 401:
          if (sentToken) onUnauthorized?.call();
          throw UnauthorizedException();

        case 403:
          throw ApiException(
            body['message'] ?? 'You are not authorized.',
            statusCode: 403,
          );

        case 404:
          throw ApiException(
            body['message'] ?? 'Resource not found.',
            statusCode: 404,
          );

        case 422:
          // Laravel validation errors: {"message", "errors": {field: [..]}}
          final raw = body is Map ? body['errors'] : null;
          final errors = <String, List<String>>{
            if (raw is Map)
              for (final e in raw.entries)
                e.key.toString(): e.value is List
                    ? (e.value as List).map((v) => v.toString()).toList()
                    : [e.value.toString()],
          };
          final first = errors.values
              .firstWhere((l) => l.isNotEmpty, orElse: () => const []);
          throw ApiException(
            first.isNotEmpty
                ? first.first
                : (body['message']?.toString() ?? 'Validation error.'),
            statusCode: 422,
            errors: errors,
          );

        case 429:
          throw ApiException(
            body['message']?.toString() ??
                'Too many tries. Please wait a little and try again.',
            statusCode: 429,
            reason: body['reason']?.toString(),
          );

        case >= 500:
          throw ServerException();

        default:
          throw ApiException(
            body['message'] ?? 'Something went wrong.',
            statusCode: response.statusCode,
          );
      }
    } on SocketException {
      debugPrint('[API] SocketException — no internet');
      throw NoInternetException();
    } on http.ClientException catch (e) {
      debugPrint('[API] ClientException: $e');
      throw NoInternetException();
    } on HandshakeException catch (e) {
      debugPrint('[API] SSL HandshakeException: $e');
      throw ApiException(
        'SSL certificate error. Check server configuration.',
        statusCode: 0,
      );
    } on TimeoutException {
      debugPrint('[API] TimeoutException');
      throw ApiException(
        'Request timed out. Please try again.',
        statusCode: 0,
      );
    } on FormatException catch (e) {
      debugPrint('[API] FormatException: $e');
      throw ApiException(
        'Invalid response from server.',
        statusCode: 0,
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      debugPrint('[API] Unexpected error: $e');
      throw ApiException(e.toString(), statusCode: 0);
    }
  }

  // ── Parse response body ───────────────────────────────────
  dynamic _parseBody(String body) {
    if (body.isEmpty) return <String, dynamic>{};
    try {
      return jsonDecode(body);
    } catch (_) {
      return <String, dynamic>{'message': body};
    }
  }

  // ── Token helpers ─────────────────────────────────────────
  Future<String?> getToken() => _storage.read(key: AppConstants.tokenKey);

  Future<void> setToken(String token) =>
      _storage.write(key: AppConstants.tokenKey, value: token);

  Future<void> clearToken() => _storage.delete(key: AppConstants.tokenKey);

  Future<bool> hasToken() async {
    final token = await _storage.read(key: AppConstants.tokenKey);
    return token != null && token.isNotEmpty;
  }
}
