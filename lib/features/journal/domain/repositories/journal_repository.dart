import '../../../../core/error/api_result.dart';
import '../entities/journal_entry.dart';

abstract interface class JournalRepository {
  /// Records a "نويت" and returns it with its id.
  Future<ApiResult<JournalEntry>> log({
    required String categoryId,
    required List<String> intentionIds,
  });

  /// Streak and stats as of now.
  Future<ApiResult<JourneyStats>> getStats();

  /// Emits whenever an entry is logged, so screens can refresh.
  Stream<void> get changes;
}
