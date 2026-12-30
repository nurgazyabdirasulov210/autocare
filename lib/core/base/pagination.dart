import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'result.dart';

class PageData<T> {
  const PageData(this.items, this.cursor, this.hasMore);
  final List<T> items;
  final Object? cursor;
  final bool hasMore;
}

class PaginatedState<T> extends Equatable {
  const PaginatedState({
    this.items = const [],
    this.loading = false,
    this.hasMore = true,
    this.error,
  });

  final List<T> items;
  final bool loading;
  final bool hasMore;
  final String? error;

  @override
  List<Object?> get props => [items, loading, hasMore, error];
}

abstract class BasePaginationCubit<T> extends Cubit<PaginatedState<T>> {
  BasePaginationCubit() : super(PaginatedState<T>());

  Object? _cursor;

  Future<Result<PageData<T>>> fetchPage(Object? cursor);

  Future<void> refresh() async {
    if (state.loading) return;
    _cursor = null;
    emit(PaginatedState<T>());
    await loadMore();
  }

  Future<void> loadMore() async {
    if (state.loading || !state.hasMore) return;
    final old = state.items;
    emit(PaginatedState<T>(items: old, loading: true));
    final result = await fetchPage(_cursor);
    if (isClosed) return;
    switch (result) {
      case Ok(:final data):
        _cursor = data.cursor;
        emit(PaginatedState<T>(
            items: [...old, ...data.items], hasMore: data.hasMore));
      case Err(:final failure):
        emit(PaginatedState<T>(items: old, error: failure.message));
    }
  }
}
