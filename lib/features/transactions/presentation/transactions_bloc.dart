import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/shared/loading/watch_cubit.dart';

/// The list that the user wants to see: at first, with another filter, after
/// each typed letter, and at the end of the loaded entries.
final class const TransactionsRequested(
  final TransactionFilter filter, {
  final int limit = pageSize,
  final bool isTyping = false,
});

const pageSize = 50;

final class const TransactionsState({
  final Load<List<TransactionItem>> list = const Loading(),

  /// What [list] was read with.
  final TransactionFilter filter = const TransactionFilter(),
  final int limit = pageSize,
}) extends Equatable {
  bool get hasMore => switch (list) {
    Ready(:final value) => value.length == limit,
    _ => false,
  };

  @override
  List<Object?> get props => [list, filter, limit];
}

/// The list of entries with search and filters.
///
/// It is a Bloc and no Cubit, because a new request has to replace the one
/// that is still running. `restartable` does that.
class TransactionsBloc extends Bloc<TransactionsRequested, TransactionsState> {
  new(this._repository) : super(const TransactionsState()) {
    on<TransactionsRequested>(_onRequested, transformer: restartable());
  }

  final TransactionRepository _repository;

  Future<void> _onRequested(
    TransactionsRequested event,
    Emitter<TransactionsState> emit,
  ) async {
    if (event.isTyping) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (emit.isDone) return; // Another letter was typed.
    }
    TransactionsState show(Load<List<TransactionItem>> list) =>
        TransactionsState(list: list, filter: event.filter, limit: event.limit);
    await emit.forEach(
      _repository.watch(event.filter, limit: event.limit),
      onData: (items) => show(Ready(items)),
      onError: (error, stack) {
        FlutterError.reportError(
          FlutterErrorDetails(exception: error, stack: stack),
        );
        return show(const LoadFailed());
      },
    );
  }
}
