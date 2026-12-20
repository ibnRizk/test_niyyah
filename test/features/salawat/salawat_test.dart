import 'package:flutter_test/flutter_test.dart';
import 'package:niyyah/core/error/api_result.dart';
import 'package:niyyah/core/error/failures.dart';
import 'package:niyyah/features/salawat/data/salawat_repository_impl.dart';
import 'package:niyyah/features/salawat/domain/salawat.dart';
import 'package:niyyah/features/salawat/presentation/salawat_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Failing implements SalawatRepository {
  @override
  Future<ApiResult<SalawatCount>> getCount() async =>
      const Success(SalawatCount(today: 5, total: 50));

  @override
  Future<ApiResult<SalawatCount>> add(int times) async =>
      const Failed(CacheFailure('disk'));
}

void main() {
  late SharedPreferences prefs;
  late DateTime now;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    now = DateTime(2026, 12, 17, 9);
  });

  SalawatRepositoryImpl repo() =>
      SalawatRepositoryImpl(prefs, clock: () => now);

  group('repository', () {
    test('counts today and in total', () async {
      final r = repo();
      await r.add(1);
      final result = await r.add(2) as Success<SalawatCount>;
      expect(result.data, const SalawatCount(today: 3, total: 3));
    });

    test('sees what the home screen widget counted', () async {
      final r = repo();
      await r.add(1);
      // The widget writes to the same preferences from outside Dart.
      SharedPreferences.setMockInitialValues({
        'salawat_day': '2026-12-17',
        'salawat_today': 8,
        'salawat_total': 40,
      });
      final seen = await r.getCount() as Success<SalawatCount>;
      expect(seen.data, const SalawatCount(today: 8, total: 40));
    });

    test('redraws the widget after counting', () async {
      var redrawn = 0;
      final r = SalawatRepositoryImpl(
        prefs,
        clock: () => now,
        onChanged: () async => redrawn++,
      );
      await r.add(1);
      expect(redrawn, 1);
    });

    test('a new day starts at zero and keeps the total', () async {
      await repo().add(4);
      now = DateTime(2026, 12, 18, 6);
      final next = await repo().getCount() as Success<SalawatCount>;
      expect(next.data, const SalawatCount(today: 0, total: 4));
    });
  });

  group('cubit', () {
    test('a tap counts at once and is saved', () async {
      final cubit = SalawatCubit(repo());
      await cubit.load();
      await cubit.tap();
      expect(cubit.state.count.today, 1);
      final saved = await repo().getCount() as Success<SalawatCount>;
      expect(saved.data.today, 1);
      await cubit.close();
    });

    test('flags the tap that reaches the daily goal', () async {
      await prefs.setString('salawat_day', '2026-12-17');
      await prefs.setInt('salawat_today', SalawatCount.defaultGoal - 1);
      final cubit = SalawatCubit(repo());
      await cubit.load();
      await cubit.tap();
      expect(cubit.state.justReachedGoal, isTrue);
      await cubit.tap();
      expect(cubit.state.justReachedGoal, isFalse);
      await cubit.close();
    });

    test('a failed save takes the tap back', () async {
      final cubit = SalawatCubit(_Failing());
      await cubit.load();
      await cubit.tap();
      expect(cubit.state.count, const SalawatCount(today: 5, total: 50));
      expect(cubit.state.saveFailed, isTrue);
      await cubit.close();
    });
  });
}
