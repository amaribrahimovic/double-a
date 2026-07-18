/// Domain-level error type. Repositories map raw exceptions (Dio errors,
/// parse errors) into a [Failure] so upper layers never depend on `dio` or
/// `dart:io`. Pair with `Either<Failure, T>` (see `utils/result/either.dart`).
sealed class Failure {
  const Failure(this.message);

  /// User-safe message. Do not leak stack traces or raw server bodies here.
  final String message;

  @override
  String toString() => '$runtimeType($message)';
}

/// No connectivity / timeout / DNS.
class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'Network error. Check your connection.']);
}

/// Non-2xx HTTP response. Carries the status code for branching.
class ServerFailure extends Failure {
  const ServerFailure(super.message, {this.statusCode});
  final int? statusCode;
}

/// Response body did not match the expected schema.
class ParseFailure extends Failure {
  const ParseFailure([super.message = 'Unexpected response from server.']);
}

/// Anything not covered above.
class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'Something went wrong.']);
}
