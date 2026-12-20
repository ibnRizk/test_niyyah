/// Typed failures that cross from the data layer to presentation.
sealed class Failure {
  const Failure([this.message]);
  final String? message;

  @override
  String toString() => '$runtimeType(${message ?? ''})';
}

/// Local storage (sqflite, preferences, bundled assets) failed.
final class CacheFailure extends Failure {
  const CacheFailure([super.message]);
}

/// The server answered with an error.
final class ServerFailure extends Failure {
  const ServerFailure([super.message, this.statusCode]);
  final int? statusCode;
}

/// No connection or the request timed out.
final class NetworkFailure extends Failure {
  const NetworkFailure([super.message]);
}

/// The session expired or the user is not signed in.
final class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([super.message]);
}
