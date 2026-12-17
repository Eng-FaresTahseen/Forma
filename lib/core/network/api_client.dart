import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'api_config.dart';
import 'api_exception.dart';
import 'token_storage.dart';

enum _Refresh { ok, rejected, unavailable }

/// The only class that talks HTTP. It
///  * adds `Authorization: Bearer <access>` to every request,
///  * on a 401 refreshes the access token ONCE (even if many requests fail
///    at the same moment) and replays the failed request,
///  * rotates the refresh token (the server returns a new one each time),
///  * calls [onSessionExpired] only when the server REJECTS the refresh
///    token (expired / revoked). A flaky connection never logs you out.
class ApiClient {
  ApiClient({required this.tokens, String? baseUrl, this.onSessionExpired})
    : _dio = Dio(_options(baseUrl)),
      _bare = Dio(_options(baseUrl)) {
    _dio.interceptors.add(
      InterceptorsWrapper(onRequest: _onRequest, onError: _onError),
    );
    // Debug builds only: one line per request (method, path, status). It never
    // prints bodies or tokens. Look for "[api]" in the Flutter console.
    if (kDebugMode) {
      _dio.interceptors.add(
        InterceptorsWrapper(
          onResponse: (r, h) {
            debugPrint(
              '[api] ${r.requestOptions.method} ${r.requestOptions.path} -> ${r.statusCode}',
            );
            h.next(r);
          },
          onError: (e, h) {
            debugPrint(
              '[api] ${e.requestOptions.method} ${e.requestOptions.path} -> '
              '${e.response?.statusCode ?? e.type.name}',
            );
            h.next(e);
          },
        ),
      );
      _bare.interceptors.add(
        InterceptorsWrapper(
          onResponse: (r, h) {
            debugPrint(
              '[api] ${r.requestOptions.method} ${r.requestOptions.path} -> ${r.statusCode}',
            );
            h.next(r);
          },
          onError: (e, h) {
            debugPrint(
              '[api] ${e.requestOptions.method} ${e.requestOptions.path} -> '
              '${e.response?.statusCode ?? e.type.name}',
            );
            h.next(e);
          },
        ),
      );
    }
  }

  final TokenStorage tokens;
  void Function()? onSessionExpired;

  /// A protected request answered 403 EMAIL_NOT_VERIFIED. The session stays
  /// valid; the app only has to show the verification screen.
  void Function()? onEmailNotVerified;

  final Dio _dio;

  /// No interceptors: used for /auth/refresh so it can never loop.
  final Dio _bare;

  Future<_Refresh>? _inflight;

  static BaseOptions _options(String? baseUrl) => BaseOptions(
    baseUrl: baseUrl ?? ApiConfig.baseUrl,
    connectTimeout: ApiConfig.connectTimeout,
    receiveTimeout: ApiConfig.receiveTimeout,
    headers: const {'Accept': 'application/json'},
    contentType: Headers.jsonContentType,
  );

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? query,
    bool auth = true,
  }) => _send('GET', path, query: query, auth: auth);

  /// [idempotencyKey]: the server must treat a repeated key as the same
  /// request (used when replaying changes saved while offline).
  ///
  /// [receiveTimeout]: overrides the default wait for ONE slow request (the AI
  /// coach can take longer than a normal call).
  Future<dynamic> post(
    String path, {
    Object? body,
    bool auth = true,
    String? idempotencyKey,
    Duration? receiveTimeout,
  }) => _send(
    'POST',
    path,
    body: body,
    auth: auth,
    idempotencyKey: idempotencyKey,
    receiveTimeout: receiveTimeout,
  );

  Future<dynamic> put(
    String path, {
    Object? body,
    bool auth = true,
    String? idempotencyKey,
  }) => _send(
    'PUT',
    path,
    body: body,
    auth: auth,
    idempotencyKey: idempotencyKey,
  );

  Future<dynamic> patch(String path, {Object? body, bool auth = true}) =>
      _send('PATCH', path, body: body, auth: auth);

  /// GET [path] WITHOUT following redirects and returns the `Location` header
  /// (null when the server did not redirect). Used for the app-update
  /// download: the endpoint needs the bearer token, which a browser cannot
  /// send, so the app asks for the redirect target itself.
  Future<String?> redirectLocation(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    try {
      final r = await _dio.get<dynamic>(
        path,
        queryParameters: query,
        options: Options(
          followRedirects: false,
          validateStatus: (s) => s != null && s >= 200 && s < 400,
          extra: {'auth': true},
        ),
      );
      return r.headers.value('location');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<dynamic> delete(
    String path, {
    bool auth = true,
    String? idempotencyKey,
  }) => _send('DELETE', path, auth: auth, idempotencyKey: idempotencyKey);

  Future<dynamic> deleteWithQuery(
    String path, {
    Map<String, dynamic>? query,
    bool auth = true,
    String? idempotencyKey,
  }) => _send(
    'DELETE',
    path,
    query: query,
    auth: auth,
    idempotencyKey: idempotencyKey,
  );

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Object? body,
    bool auth = true,
    String? idempotencyKey,
    Duration? receiveTimeout,
  }) async {
    try {
      final r = await _dio.request<dynamic>(
        path,
        data: body,
        queryParameters: query,
        options: Options(
          method: method,
          receiveTimeout: receiveTimeout,
          extra: {'auth': auth},
          headers: {
            'Idempotency-Key': ?idempotencyKey,
          },
        ),
      );
      return r.data;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> _onRequest(RequestOptions o, RequestInterceptorHandler h) async {
    if (o.extra['auth'] != false) {
      final t = await tokens.access;
      if (t != null) o.headers['Authorization'] = 'Bearer $t';
    }
    h.next(o);
  }

  Future<void> _onError(DioException e, ErrorInterceptorHandler h) async {
    final req = e.requestOptions;
    final wantsAuth = req.extra['auth'] != false;
    final data = e.response?.data;
    if (wantsAuth &&
        e.response?.statusCode == 403 &&
        data is Map &&
        data['code'] == ApiException.emailNotVerified) {
      onEmailNotVerified?.call();
    }
    if (e.response?.statusCode != 401 ||
        !wantsAuth ||
        req.extra['retried'] == true) {
      return h.next(e);
    }

    switch (await _refreshOnce()) {
      case _Refresh.ok:
        try {
          req.extra['retried'] = true;
          req.headers['Authorization'] = 'Bearer ${await tokens.access}';
          // A multipart body can only be sent once: replay a fresh copy.
          final body = req.data;
          if (body is FormData) req.data = body.clone();
          return h.resolve(await _dio.fetch<dynamic>(req));
        } on DioException catch (e2) {
          return h.next(e2);
        }
      case _Refresh.rejected:
        await tokens.clear();
        onSessionExpired?.call();
        return h.next(e);
      case _Refresh.unavailable:
        return h.next(e);
    }
  }

  /// Many requests can fail with 401 together; only one refresh runs.
  Future<_Refresh> _refreshOnce() =>
      _inflight ??= _doRefresh().whenComplete(() => _inflight = null);

  Future<_Refresh> _doRefresh() async {
    final rt = await tokens.refresh;
    if (rt == null) return _Refresh.rejected;
    try {
      final r = await _bare.post<dynamic>(
        ApiConfig.url('auth', 'refresh'),
        data: {'refreshToken': rt},
      );
      final d = r.data;
      if (d is! Map ||
          d['accessToken'] is! String ||
          d['refreshToken'] is! String) {
        return _Refresh.rejected;
      }
      await tokens.save(
        access: d['accessToken'] as String,
        refresh: d['refreshToken'] as String,
      );
      return _Refresh.ok;
    } on DioException catch (e) {
      final c = e.response?.statusCode;
      return (c == 400 || c == 401 || c == 403)
          ? _Refresh.rejected
          : _Refresh.unavailable;
    } catch (_) {
      return _Refresh.unavailable;
    }
  }
}
