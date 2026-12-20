import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/api_result.dart';
import '../../../../core/error/failures.dart';
import '../../../journal/domain/repositories/journal_repository.dart';
import '../../domain/entities/intention.dart';
import '../../domain/repositories/intentions_repository.dart';

sealed class SessionState extends Equatable {
  const SessionState();
  @override
  List<Object?> get props => [];
}

final class SessionLoading extends SessionState {
  const SessionLoading();
}

final class SessionError extends SessionState {
  const SessionError(this.failure);
  final Failure failure;
  @override
  List<Object?> get props => [failure.message];
}

final class SessionSelecting extends SessionState {
  const SessionSelecting({
    required this.category,
    required this.selected,
    this.saving = false,
    this.saveFailed = false,
  });

  final IntentionCategory category;
  final Set<String> selected;
  final bool saving;

  /// Set once when "نويت" could not be saved, for a snackbar.
  final bool saveFailed;

  bool isSelected(Intention i) => selected.contains(i.id);

  @override
  List<Object?> get props => [category, selected, saving, saveFailed];
}

final class SessionDone extends SessionState {
  const SessionDone({required this.category, required this.selected});
  final IntentionCategory category;
  final Set<String> selected;
  @override
  List<Object?> get props => [category, selected];
}

/// Choosing the intentions for one action, then "نويت".
class IntentionSessionCubit extends Cubit<SessionState> {
  IntentionSessionCubit({
    required this.categoryId,
    required IntentionsRepository intentions,
    required JournalRepository journal,
    this.preselected = 3,
  }) : _intentions = intentions,
       _journal = journal,
       super(const SessionLoading());

  final String categoryId;
  final IntentionsRepository _intentions;
  final JournalRepository _journal;

  /// How many intentions start ticked, so one tap is enough to begin.
  final int preselected;

  Future<void> load({String? highlightId}) async {
    emit(const SessionLoading());
    switch (await _intentions.getCategory(categoryId)) {
      case Failed(:final failure):
        emit(SessionError(failure));
      case Success(data: final category):
        final ids = category.intentions.map((i) => i.id).toList();
        final selected = highlightId != null && ids.contains(highlightId)
            ? {highlightId}
            : ids.take(preselected).toSet();
        emit(SessionSelecting(category: category, selected: selected));
    }
  }

  void toggle(String intentionId) {
    final s = state;
    if (s is! SessionSelecting || s.saving) return;
    final next = {...s.selected};
    if (!next.remove(intentionId)) next.add(intentionId);
    emit(SessionSelecting(category: s.category, selected: next));
  }

  Future<void> confirm() async {
    final s = state;
    if (s is! SessionSelecting || s.selected.isEmpty || s.saving) return;
    emit(
      SessionSelecting(
        category: s.category,
        selected: s.selected,
        saving: true,
      ),
    );
    final ordered = s.category.intentions
        .map((i) => i.id)
        .where(s.selected.contains)
        .toList();
    final result = await _journal.log(
      categoryId: s.category.id,
      intentionIds: ordered,
    );
    if (isClosed) return;
    switch (result) {
      case Success():
        emit(SessionDone(category: s.category, selected: s.selected));
      case Failed():
        emit(
          SessionSelecting(
            category: s.category,
            selected: s.selected,
            saveFailed: true,
          ),
        );
    }
  }

  /// Back from the "accepted" view to choosing.
  void edit() {
    final s = state;
    if (s is SessionDone) {
      emit(SessionSelecting(category: s.category, selected: s.selected));
    }
  }
}
