import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/api_result.dart';
import '../../../../core/utils/log.dart';
import '../../domain/adhkar.dart';

class AdhkarOverviewState extends Equatable {
  const AdhkarOverviewState({this.summaries = const {}});

  /// Empty until loaded, or if loading failed (the buttons still work).
  final Map<AdhkarPeriod, WirdSummary> summaries;

  @override
  List<Object?> get props => [summaries];
}

/// Today's progress of both wirds, for the home buttons.
class AdhkarOverviewCubit extends Cubit<AdhkarOverviewState> {
  AdhkarOverviewCubit(this._repository) : super(const AdhkarOverviewState()) {
    _sub = _repository.changes.listen((_) => load());
  }

  final AdhkarRepository _repository;
  late final StreamSubscription<void> _sub;

  Future<void> load() async {
    final result = await _repository.getSummaries();
    if (isClosed) return;
    switch (result) {
      case Success(data: final list):
        emit(
          AdhkarOverviewState(summaries: {for (final s in list) s.period: s}),
        );
      case Failed(:final failure):
        Log.w('Adhkar progress unavailable: $failure');
    }
  }

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}
