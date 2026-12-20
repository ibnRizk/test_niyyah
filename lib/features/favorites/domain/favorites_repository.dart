import '../../../core/error/api_result.dart';

abstract interface class FavoritesRepository {
  /// Ids of favorite intentions, newest first.
  Future<ApiResult<List<String>>> getFavoriteIds();

  /// Adds or removes [intentionId]; returns whether it is now a favorite.
  Future<ApiResult<bool>> toggle(String intentionId);
}
