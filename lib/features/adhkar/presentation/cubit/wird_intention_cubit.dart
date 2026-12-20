import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/api_result.dart';
import '../../../intentions/domain/entities/intention.dart';
import '../../../intentions/domain/repositories/intentions_repository.dart';
import '../../../journal/domain/repositories/journal_repository.dart';
import '../../domain/adhkar.dart';

sealed class WirdIntentionState extends Equatable {
  const WirdIntentionState();
  @override
  List<Object?> get props => [];
}

/// Loading, or the intentions are not available: nothing is shown.
final class WirdIntentionHidden extends WirdIntentionState {
  const WirdIntentionHidden();
}

final class WirdIntentionReady extends WirdIntentionState {
  const WirdIntentionReady({
    required this.intentions,
    required this.selected,
    required this.intended,
    this.saving = false,
    this.saveFailed = false,
  });

  final List<Intention> intentions;
  final Set<String> selected;

  /// Already intended before this wird today.
  final bool intended;
  final bool saving;
  final bool saveFailed;

  bool isSelected(Intention i) => selected.contains(i.id);

  WirdIntentionReady copyWith({
    Set<String>? selected,
    bool? intended,
    bool? saving,
    bool saveFailed = false,
  }) => WirdIntentionReady(
    intentions: intentions,
    selected: selected ?? this.selected,
    intended: intended ?? this.intended,
    saving: saving ?? this.saving,
    saveFailed: saveFailed,
  );

  @override
  List<Object?> get props => [
    intentions,
    selected,
    intended,
    saving,
    saveFailed,
  ];
}

/// The intentions called up before a wird: those of dhikr, or of sleep
/// before the bedtime adhkar.
class WirdIntentionCubit extends Cubit<WirdIntentionState> {
  WirdIntentionCubit({
    required this.period,
    required IntentionsRepository intentions,
    required JournalRepository journal,
    required AdhkarRepository adhkar,
  }) : _intentions = intentions,
       _journal = journal,
       _adhkar = adhkar,
       super(const WirdIntentionHidden());

  final AdhkarPeriod period;
  final IntentionsRepository _intentions;
  final JournalRepository _journal;
  final AdhkarRepository _adhkar;

  Future<void> load() async {
    final result = await _intentions.getCategory(period.intentionCategoryId);
    if (result is! Success<IntentionCategory>) return;
    final intentions = result.data.intentions;
    if (intentions.isEmpty) return;
    final intended = await _adhkar.isIntendedToday(period);
    if (isClosed) return;
    emit(
      WirdIntentionReady(
        intentions: intentions,
        // All of them start ticked: one tap calls them all up.
        selected: {for (final i in intentions) i.id},
        intended: intended,
      ),
    );
  }

  void toggle(String intentionId) {
    final s = state;
    if (s is! WirdIntentionReady || s.intended) return;
    final selected = {...s.selected};
    if (!selected.remove(intentionId)) selected.add(intentionId);
    emit(s.copyWith(selected: selected));
  }

  /// Records the selected intentions in the journal.
  Future<void> intend() async {
    final s = state;
    if (s is! WirdIntentionReady ||
        s.intended ||
        s.saving ||
        s.selected.isEmpty) {
      return;
    }
    emit(s.copyWith(saving: true));
    final ids = [
      for (final i in s.intentions)
        if (s.selected.contains(i.id)) i.id,
    ];
    final logged = await _journal.log(
      categoryId: period.intentionCategoryId,
      intentionIds: ids,
    );
    if (logged is Success) await _adhkar.markIntendedToday(period);
    if (isClosed) return;
    emit(
      logged is Success
          ? s.copyWith(intended: true, saving: false)
          : s.copyWith(saving: false, saveFailed: true),
    );
  }
}
