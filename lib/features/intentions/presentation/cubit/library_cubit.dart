import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/api_result.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/intention.dart';
import '../../domain/repositories/intentions_repository.dart';

enum LibraryTab { all, favorites, mine }

enum LibraryStatus { loading, ready, error }

class LibraryState extends Equatable {
  const LibraryState({
    this.status = LibraryStatus.loading,
    this.tab = LibraryTab.all,
    this.categories = const [],
    this.query = '',
    this.results = const [],
    this.failure,
  });

  final LibraryStatus status;
  final LibraryTab tab;
  final List<IntentionCategory> categories;
  final String query;
  final List<Intention> results;
  final Failure? failure;

  bool get searching => query.trim().isNotEmpty;

  List<Intention> get allIntentions => [
    for (final c in categories) ...c.intentions,
  ];

  List<Intention> get custom => allIntentions.where((i) => i.isCustom).toList();

  IntentionCategory? categoryOf(String id) {
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  Intention? intentionById(String id) {
    for (final i in allIntentions) {
      if (i.id == id) return i;
    }
    return null;
  }

  LibraryState copyWith({
    LibraryStatus? status,
    LibraryTab? tab,
    List<IntentionCategory>? categories,
    String? query,
    List<Intention>? results,
    Failure? failure,
  }) => LibraryState(
    status: status ?? this.status,
    tab: tab ?? this.tab,
    categories: categories ?? this.categories,
    query: query ?? this.query,
    results: results ?? this.results,
    failure: failure ?? this.failure,
  );

  @override
  List<Object?> get props => [status, tab, categories, query, results, failure];
}

class LibraryCubit extends Cubit<LibraryState> {
  LibraryCubit(this._repository) : super(const LibraryState()) {
    _sub = _repository.libraryChanges.listen((_) => load());
  }

  final IntentionsRepository _repository;
  late final StreamSubscription<void> _sub;
  Timer? _debounce;

  Future<void> load() async {
    final result = await _repository.getCategories();
    if (isClosed) return;
    switch (result) {
      case Success(:final data):
        emit(state.copyWith(status: LibraryStatus.ready, categories: data));
      case Failed(:final failure):
        emit(state.copyWith(status: LibraryStatus.error, failure: failure));
    }
  }

  void selectTab(LibraryTab tab) => emit(state.copyWith(tab: tab));

  void search(String query) {
    emit(state.copyWith(query: query));
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () async {
      final result = await _repository.search(query);
      if (isClosed || state.query != query) return;
      if (result case Success(:final data)) {
        emit(state.copyWith(results: data));
      }
    });
  }

  Future<bool> addCustom({
    required String categoryId,
    required String title,
  }) async {
    final result = await _repository.addCustomIntention(
      categoryId: categoryId,
      title: title,
    );
    if (result is Failed) return false;
    await load();
    return true;
  }

  Future<void> deleteCustom(String id) async {
    await _repository.deleteCustomIntention(id);
    await load();
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    _sub.cancel();
    return super.close();
  }
}
