import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/api_result.dart';
import '../../../core/error/failures.dart';
import '../../intentions/domain/entities/intention.dart';
import '../../intentions/domain/repositories/intentions_repository.dart';
import '../domain/entities/journal_entry.dart';
import '../domain/repositories/journal_repository.dart';

sealed class JourneyState extends Equatable {
  const JourneyState();
  @override
  List<Object?> get props => [];
}

final class JourneyLoading extends JourneyState {
  const JourneyLoading();
}

final class JourneyError extends JourneyState {
  const JourneyError(this.failure);
  final Failure failure;
  @override
  List<Object?> get props => [failure.message];
}

final class JourneyLoaded extends JourneyState {
  const JourneyLoaded({required this.stats, required this.categories});
  final JourneyStats stats;
  final Map<String, IntentionCategory> categories;
  @override
  List<Object?> get props => [stats, categories];
}

class JourneyCubit extends Cubit<JourneyState> {
  JourneyCubit(this._journal, this._intentions)
    : super(const JourneyLoading()) {
    _sub = _journal.changes.listen((_) => load());
  }

  final JournalRepository _journal;
  final IntentionsRepository _intentions;
  late final StreamSubscription<void> _sub;

  Future<void> load() async {
    final stats = await _journal.getStats();
    final categories = await _intentions.getCategories();
    if (isClosed) return;
    switch ((stats, categories)) {
      case (Success(data: final s), Success(data: final c)):
        emit(JourneyLoaded(stats: s, categories: {for (final x in c) x.id: x}));
      case (Failed(:final failure), _):
      case (_, Failed(:final failure)):
        emit(JourneyError(failure));
    }
  }

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
