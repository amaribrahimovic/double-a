import 'dart:convert';
import 'dart:developer' as developer;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Dio interceptor that logs each request's URL + body and each response's body
/// (plus errors). Active in debug builds only — production stays quiet.
///
/// Uses `dart:developer`'s `log` so long JSON bodies aren't truncated the way
/// `print`/`debugPrint` can be.
class LoggingInterceptor extends Interceptor {
  const LoggingInterceptor();

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (kDebugMode) {
      final url = '${options.baseUrl}${options.path}';
      developer.log(
        '→ ${options.method} $url\n'
        'data: ${_pretty(options.data)}',
        name: 'DIO',
      );
    }
    handler.next(options);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    if (kDebugMode) {
      final url =
          '${response.requestOptions.baseUrl}${response.requestOptions.path}';
      developer.log(
        '← ${response.statusCode} $url\n'
        'body: ${_pretty(response.data)}',
        name: 'DIO',
      );
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      final url =
          '${err.requestOptions.baseUrl}${err.requestOptions.path}';
      developer.log(
        '✖ ${err.response?.statusCode ?? ''} $url\n'
        'error: ${err.message}\n'
        'body: ${_pretty(err.response?.data)}',
        name: 'DIO',
        error: err,
      );
    }
    handler.next(err);
  }

  /// Pretty-print JSON-ish payloads; fall back to `toString()`.
  String _pretty(Object? data) {
    if (data == null) return 'null';
    try {
      if (data is String) return data;
      return const JsonEncoder.withIndent('  ').convert(data);
    } catch (_) {
      return data.toString();
    }
  }
}
