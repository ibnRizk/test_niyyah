import '../../../../core/error/api_result.dart';
import '../../../../core/error/exceptions.dart';
import '../../domain/entities/intention.dart';
import '../../domain/repositories/intentions_repository.dart';
import '../datasources/intentions_local_data_source.dart';

class IntentionsRepositoryImpl implements IntentionsRepository {
  IntentionsRepositoryImpl({
    required IntentionsAssetDataSource library,
    required CustomIntentionsDataSource custom,
    DateTime Function()? clock,
  }) : _library = library,
       _custom = custom,
       _clock = clock ?? DateTime.now;

  final IntentionsAssetDataSource _library;
  final CustomIntentionsDataSource _custom;
  final DateTime Function() _clock;

  @override
  Stream<void> get libraryChanges => _library.changes;

  @override
  Future<ApiResult<List<IntentionCategory>>> getCategories() => guard(_merged);

  @override
  Future<ApiResult<IntentionCategory>> getCategory(String id) =>
      guard(() async {
        final all = await _merged();
        for (final c in all) {
          if (c.id == id) return c;
        }
        throw CacheException('Unknown category "$id"');
      });

  @override
  Future<ApiResult<List<Intention>>> search(String query) => guard(() async {
    final q = query.trim();
    if (q.isEmpty) return const <Intention>[];
    final all = await _merged();
    return [
      for (final c in all)
        for (final i in c.intentions)
          if (i.title.contains(q) ||
              c.title.contains(q) ||
              c.moment.contains(q) ||
              (i.evidence?.text.contains(q) ?? false))
            i,
    ];
  });

  @override
  Future<ApiResult<List<Intention>>> getCustomIntentions() =>
      guard(_custom.getAll);

  @override
  Future<ApiResult<Intention>> addCustomIntention({
    required String categoryId,
    required String title,
  }) => guard(() async {
    final text = title.trim();
    if (text.isEmpty) throw const CacheException('Empty intention');
    final now = _clock();
    final intention = Intention(
      id: 'custom_${now.microsecondsSinceEpoch}',
      categoryId: categoryId,
      title: LocalizedText.same(text),
      isCustom: true,
    );
    await _custom.insert(intention, now);
    return intention;
  });

  @override
  Future<ApiResult<void>> deleteCustomIntention(String id) =>
      guard(() => _custom.delete(id));

  Future<List<IntentionCategory>> _merged() async {
    final library = await _library.load();
    final custom = await _custom.getAll();
    if (custom.isEmpty) return library;
    return [
      for (final c in library)
        c.copyWith(
          intentions: [
            ...c.intentions,
            ...custom.where((i) => i.categoryId == c.id),
          ],
        ),
    ];
  }
}
