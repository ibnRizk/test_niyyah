import 'exceptions.dart';
import 'failures.dart';

/// What every repository returns: a value or a typed [Failure].
sealed class ApiResult<T> {
  const ApiResult();

  R when<R>({
    required R Function(T data) success,
    required R Function(Failure failure) failure,
  }) => switch (this) {
    Success<T>(:final data) => success(data),
    Failed<T>(failure: final f) => failure(f),
  };
}

final class Success<T> extends ApiResult<T> {
  const Success(this.data);
  final T data;
}

final class Failed<T> extends ApiResult<T> {
  const Failed(this.failure);
  final Failure failure;
}

/// Runs [body] and maps data-layer exceptions to failures, so repositories
/// catch errors at one boundary.
Future<ApiResult<T>> guard<T>(Future<T> Function() body) async {
  try {
    return Success(await body());
  } on UnauthorizedException catch (e) {
    return Failed(UnauthorizedFailure(e.message));
  } on NetworkException catch (e) {
    return Failed(NetworkFailure(e.message));
  } on ServerException catch (e) {
    return Failed(ServerFailure(e.message, e.statusCode));
  } on CacheException catch (e) {
    return Failed(CacheFailure(e.message));
  } catch (e) {
    return Failed(CacheFailure(e.toString()));
  }
}
