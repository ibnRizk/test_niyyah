import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/api_result.dart';
import '../domain/favorites_repository.dart';

class FavoritesState extends Equatable {
  const FavoritesState({this.ids = const [], this.loaded = false});

  /// Newest first.
  final List<String> ids;
  final bool loaded;

  bool contains(String id) => ids.contains(id);

  @override
  List<Object?> get props => [ids, loaded];
}

/// App-wide favorites, so every heart stays in sync.
class FavoritesCubit extends Cubit<FavoritesState> {
  FavoritesCubit(this._repository) : super(const FavoritesState());

  final FavoritesRepository _repository;

  Future<void> load() async {
    final result = await _repository.getFavoriteIds();
    if (result case Success(:final data)) {
      emit(FavoritesState(ids: data, loaded: true));
    } else {
      emit(FavoritesState(ids: state.ids, loaded: true));
    }
  }

  /// Optimistic toggle; rolls back if saving fails. Returns the new value.
  Future<bool> toggle(String intentionId) async {
    final before = state.ids;
    final adding = !before.contains(intentionId);
    emit(
      FavoritesState(
        ids: adding
            ? [intentionId, ...before]
            : before.where((id) => id != intentionId).toList(),
        loaded: true,
      ),
    );
    final result = await _repository.toggle(intentionId);
    if (result is Failed<bool>) {
      emit(FavoritesState(ids: before, loaded: true));
      return !adding;
    }
    return adding;
  }
}
