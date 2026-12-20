import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:niyyah/core/error/api_result.dart';
import 'package:niyyah/core/error/failures.dart';
import 'package:niyyah/features/adhkar/domain/adhkar.dart';
import 'package:niyyah/features/adhkar/presentation/cubit/wird_intention_cubit.dart';
import 'package:niyyah/features/intentions/domain/entities/intention.dart';
import 'package:niyyah/features/intentions/domain/repositories/intentions_repository.dart';
import 'package:niyyah/features/journal/domain/entities/journal_entry.dart';
import 'package:niyyah/features/journal/domain/repositories/journal_repository.dart';

class _Intentions implements IntentionsRepository {
  @override
  Stream<void> get libraryChanges => const Stream.empty();

  bool missing = false;

  @override
  Future<ApiResult<IntentionCategory>> getCategory(String id) async {
    if (missing || (id != dhikrCategoryId && id != sleepCategoryId)) {
      return const Failed(CacheFailure('none'));
    }
    return Success(
      IntentionCategory(
        id: id,
        icon: id,
        tone: 'gold',
        title: const LocalizedText.same('dhikr'),
        moment: const LocalizedText.same(''),
        intro: const LocalizedText.same(''),
        intentions: [
          for (final i in ['${id}_a', '${id}_b', '${id}_c'])
            Intention(id: i, categoryId: id, title: LocalizedText.same(i)),
        ],
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Journal implements JournalRepository {
  final logged = <String>[];
  bool fail = false;

  @override
  Stream<void> get changes => const Stream.empty();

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
    return Success(
      JournalEntry(
        categoryId: categoryId,
        intentionIds: intentionIds,
        createdAt: DateTime(2026),
      ),
    );
  }
}

class _Adhkar implements AdhkarRepository {
  final intended = <AdhkarPeriod>{};

  @override
  Future<bool> isIntendedToday(AdhkarPeriod period) async =>
      intended.contains(period);

  @override
  Future<ApiResult<void>> markIntendedToday(AdhkarPeriod period) async {
    intended.add(period);
    return const Success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Intentions intentions;
  late _Journal journal;
  late _Adhkar adhkar;

  WirdIntentionCubit cubit([AdhkarPeriod period = AdhkarPeriod.morning]) =>
      WirdIntentionCubit(
        period: period,
        intentions: intentions,
        journal: journal,
        adhkar: adhkar,
      );

  setUp(() {
    intentions = _Intentions();
    journal = _Journal();
    adhkar = _Adhkar();
  });

  test('starts with every dhikr intention selected', () async {
    final c = cubit();
    await c.load();
    final s = c.state as WirdIntentionReady;
    expect(s.selected, {'dhikr_a', 'dhikr_b', 'dhikr_c'});
    expect(s.intended, isFalse);
    await c.close();
  });

  test('stays hidden when the dhikr action is missing', () async {
    intentions.missing = true;
    final c = cubit();
    await c.load();
    expect(c.state, isA<WirdIntentionHidden>());
    await c.close();
  });

  test('intend logs the selected intentions as dhikr', () async {
    final c = cubit();
    await c.load();
    c.toggle('dhikr_b');
    await c.intend();
    expect(journal.logged, ['dhikr:dhikr_a,dhikr_c']);
    expect((c.state as WirdIntentionReady).intended, isTrue);
    expect(adhkar.intended, {AdhkarPeriod.morning});
    await c.close();
  });

  test('opens as intended when done earlier today', () async {
    adhkar.intended.add(AdhkarPeriod.morning);
    final c = cubit();
    await c.load();
    expect((c.state as WirdIntentionReady).intended, isTrue);
    await c.close();
  });

  test('a failed save reports it and can be retried', () async {
    journal.fail = true;
    final c = cubit();
    await c.load();
    await c.intend();
    final s = c.state as WirdIntentionReady;
    expect((s.intended, s.saveFailed), (false, true));
    expect(adhkar.intended, isEmpty);
    await c.close();
  });

  test('nothing is logged with no intention selected', () async {
    final c = cubit();
    await c.load();
    for (final id in ['dhikr_a', 'dhikr_b', 'dhikr_c']) {
      c.toggle(id);
    }
    await c.intend();
    expect(journal.logged, isEmpty);
    await c.close();
  });

  test('the bedtime adhkar call up the intentions of sleep', () async {
    final c = cubit(AdhkarPeriod.sleep);
    await c.load();
    await c.intend();
    expect(journal.logged, ['sleep:sleep_a,sleep_b,sleep_c']);
    expect(adhkar.intended, {AdhkarPeriod.sleep});
    await c.close();
  });
}
