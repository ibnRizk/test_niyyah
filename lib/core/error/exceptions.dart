/// Exceptions thrown inside the data layer and mapped to `Failure`s at the
/// repository boundary.
sealed class AppException implements Exception {
  const AppException([this.message]);
  final String? message;

  @override
  String toString() => '$runtimeType(${message ?? ''})';
}

final class CacheException extends AppException {
  const CacheException([super.message]);
}

final class ServerException extends AppException {
  const ServerException([super.message, this.statusCode]);
  final int? statusCode;
}

final class NetworkException extends AppException {
  const NetworkException([super.message]);
}

final class UnauthorizedException extends AppException {
  const UnauthorizedException([super.message]);
}
