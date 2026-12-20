import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:niyyah/core/error/api_result.dart';
import 'package:niyyah/core/error/failures.dart';
import 'package:niyyah/features/intentions/domain/entities/intention.dart';
import 'package:niyyah/features/intentions/domain/repositories/intentions_repository.dart';
import 'package:niyyah/features/intentions/presentation/cubit/home_cubit.dart';
import 'package:niyyah/features/journal/domain/entities/journal_entry.dart';
import 'package:niyyah/features/journal/domain/repositories/journal_repository.dart';

Intention _intention(String id, String cat) =>
    Intention(id: id, categoryId: cat, title: LocalizedText.same(id));

IntentionCategory _category(String id, List<String> ids) => IntentionCategory(
  id: id,
  icon: id,
  tone: 'amber',
  title: LocalizedText.same(id),
  moment: const LocalizedText.same(''),
  intro: const LocalizedText.same(''),
  intentions: [for (final i in ids) _intention(i, id)],
);

class _Intentions implements IntentionsRepository {
  @override
  Stream<void> get libraryChanges => const Stream.empty();

  @override
  Future<ApiResult<List<IntentionCategory>>> getCategories() async => Success([
    _category('food', ['f1', 'f2', 'f3']),
    _category('sleep', ['s1', 's2']),
  ]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Journal implements JournalRepository {
  final logged = <String>[];
  final _changes = StreamController<void>.broadcast();
  bool fail = false;

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<ApiResult<JourneyStats>> getStats() async =>
      const Success(JourneyStats.empty);

  @override
  Future<ApiResult<JournalEntry>> log({
    required String categoryId,
    required List<String> intentionIds,
  }) async {
    if (fail) return const Failed(CacheFailure('disk'));
    logged.add('$categoryId:${intentionIds.join(',')}');
    _changes.add(null);
    return Success(
      JournalEntry(
        categoryId: categoryId,
        intentionIds: intentionIds,
        createdAt: DateTime(2026),
      ),
    );
  }
}

void main() {
  late _Journal journal;
  late DateTime now;
  late HomeCubit cubit;

  setUp(() {
    journal = _Journal();
    now = DateTime(2026, 12, 17, 13); // the food slot
    cubit = HomeCubit(
      _Intentions(),
      journal,
      clock: () => now,
      random: Random(7),
      slotCheck: const Duration(hours: 1),
    );
  });

  tearDown(() => cubit.close());

  Intention shown() => (cubit.state as HomeLoaded).intentionOfDay!;

  test('shows an intention of the action that fits the time', () async {
    await cubit.load();
    expect(shown().categoryId, 'food');
    expect((cubit.state as HomeLoaded).suggested!.id, 'food');
  });

  test('intend records the shown intention and swaps it at once', () async {
    await cubit.load();
    final before = shown();
    final saved = await cubit.intend();
    await pumpEventQueue();

    expect(saved, isTrue);
    expect(journal.logged, ['food:${before.id}']);
    expect(shown().id, isNot(before.id));
    expect(shown().categoryId, 'food');
  });

  test('intend reports a failed save', () async {
    await cubit.load();
    journal.fail = true;
    expect(await cubit.intend(), isFalse);
  });

  test('a new time slot brings an intention of its action', () async {
    await cubit.load();
    now = DateTime(2026, 12, 17, 23);
    cubit.refreshSlot();
    expect(shown().categoryId, 'sleep');
    expect((cubit.state as HomeLoaded).suggested!.id, 'sleep');
  });

  test('the same time slot keeps the shown intention', () async {
    await cubit.load();
    final before = shown();
    now = DateTime(2026, 12, 17, 14);
    cubit.refreshSlot();
    expect(shown(), before);
  });
}
