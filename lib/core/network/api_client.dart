import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../error/exceptions.dart';

/// HTTP client for the upcoming backend.
///
/// Set the server with `--dart-define=API_BASE_URL=https://…`. Responses are
/// decoded JSON; failures are thrown as [AppException]s for repositories to
/// map with `guard`.
class ApiClient {
  ApiClient({required TokenStorage tokens, Dio? dio}) : _dio = dio ?? Dio() {
    _dio.options
      ..baseUrl = baseUrl
      ..connectTimeout = const Duration(seconds: 15)
      ..receiveTimeout = const Duration(seconds: 20)
      ..contentType = Headers.jsonContentType
      ..headers[HttpHeaders.acceptHeader] = 'application/json';
    _dio.interceptors.add(_AuthInterceptor(tokens));
    if (kDebugMode) {
      // Request lines and errors only: bodies carry the push token, and
      // whole content responses would flood the console.
      _dio.interceptors.add(
        LogInterceptor(
          requestHeader: false,
          responseHeader: false,
          responseBody: false,
        ),
      );
    }
  }

  static const baseUrl = String.fromEnvironment('API_BASE_URL');

  final Dio _dio;

  void setLanguage(String languageCode) =>
      _dio.options.headers[HttpHeaders.acceptLanguageHeader] = languageCode;

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _dio.get(path, queryParameters: query));

  /// GET that sends [etag] as `If-None-Match`, so an unchanged resource
  /// comes back as `304` with no body.
  Future<ConditionalResponse> getIfChanged(String path, {String? etag}) async {
    if (baseUrl.isEmpty) {
      throw const ServerException('API_BASE_URL is not configured');
    }
    try {
      final response = await _dio.get<dynamic>(
        path,
        options: Options(
          headers: {
            if (etag != null && etag.isNotEmpty)
              HttpHeaders.ifNoneMatchHeader: etag,
          },
          validateStatus: (s) => s != null && s >= 200 && s < 300 || s == 304,
        ),
      );
      if (response.statusCode == 304) return const NotModified();
      return Modified(
        response.data,
        response.headers.value(HttpHeaders.etagHeader),
      );
    } on DioException catch (e) {
      throw _map(e);
    }
  }

  Future<dynamic> post(String path, {Object? body}) =>
      _send(() => _dio.post(path, data: body));

  Future<dynamic> put(String path, {Object? body}) =>
      _send(() => _dio.put(path, data: body));

  Future<dynamic> delete(String path, {Object? body}) =>
      _send(() => _dio.delete(path, data: body));

  Future<dynamic> _send(Future<Response<dynamic>> Function() call) async {
    if (baseUrl.isEmpty) {
      throw const ServerException('API_BASE_URL is not configured');
    }
    try {
      final response = await call();
      return response.data;
    } on DioException catch (e) {
      throw _map(e);
    }
  }

  AppException _map(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return NetworkException(e.message);
      case DioExceptionType.badResponse:
        final status = e.response?.statusCode;
        if (status == 401) return UnauthorizedException(_message(e));
        return ServerException(_message(e), status);
      default:
        return ServerException(e.message);
    }
  }

  String? _message(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['message'] is String) {
      return data['message'] as String;
    }
    return e.message;
  }
}

/// The answer to [ApiClient.getIfChanged].
sealed class ConditionalResponse {
  const ConditionalResponse();
}

/// `304`: what the app has is current.
final class NotModified extends ConditionalResponse {
  const NotModified();
}

/// `200`: a new body, with the `ETag` to send next time.
final class Modified extends ConditionalResponse {
  const Modified(this.data, this.etag);
  final dynamic data;
  final String? etag;
}

class _AuthInterceptor extends Interceptor {
  _AuthInterceptor(this._tokens);
  final TokenStorage _tokens;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _tokens.accessToken();
    if (token != null && token.isNotEmpty) {
      options.headers[HttpHeaders.authorizationHeader] = 'Bearer $token';
    }
    handler.next(options);
  }
}

/// Keeps auth tokens in the platform keystore.
class TokenStorage {
  TokenStorage([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _access = 'access_token';

  Future<String?> accessToken() => _storage.read(key: _access);
  Future<void> saveAccessToken(String token) =>
      _storage.write(key: _access, value: token);
  Future<void> clear() => _storage.delete(key: _access);
}
