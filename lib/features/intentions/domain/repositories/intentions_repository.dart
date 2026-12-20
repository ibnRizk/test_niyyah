import '../../../../core/error/api_result.dart';
import '../entities/intention.dart';

abstract interface class IntentionsRepository {
  /// All actions with their intentions, the user's own included.
  Future<ApiResult<List<IntentionCategory>>> getCategories();

  Future<ApiResult<IntentionCategory>> getCategory(String id);

  /// Intentions whose title, evidence or action matches [query].
  Future<ApiResult<List<Intention>>> search(String query);

  Future<ApiResult<List<Intention>>> getCustomIntentions();

  Future<ApiResult<Intention>> addCustomIntention({
    required String categoryId,
    required String title,
  });

  Future<ApiResult<void>> deleteCustomIntention(String id);

  /// Emits when newer actions and intentions arrived from the server.
  Stream<void> get libraryChanges;
}
