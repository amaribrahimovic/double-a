import 'package:dio/dio.dart';

import '../config/config.dart';
import 'logging_interceptor.dart';

/// Builds the configured [Dio] instance that Retrofit repositories are built
/// on top of. One place to set base URL, timeouts and interceptors (auth
/// token, logging) so every repository shares the same networking policy.
class DioClient {
  const DioClient._();

  static Dio create() {
    final dio = Dio(
      BaseOptions(
        baseUrl: Config.apiBaseUrl,
        connectTimeout: Config.connectTimeout,
        receiveTimeout: Config.receiveTimeout,
        contentType: 'application/json',
      ),
    );

    // Logs request URL/data + response body in debug builds.
    dio.interceptors.add(const LoggingInterceptor());
    // Attach further interceptors here, e.g. an auth-token injector.
    // dio.interceptors.add(AuthInterceptor());

    return dio;
  }
}
