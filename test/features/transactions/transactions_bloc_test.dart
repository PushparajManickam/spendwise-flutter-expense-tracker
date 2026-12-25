import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/features/transactions/presentation/transactions_bloc.dart';
import 'package:spendwise/shared/loading/watch_cubit.dart';

/// Keeps one stream for each request, so a test decides when it answers.
class _Repository implements TransactionRepository {
  final requests =
      <(String text, int limit, StreamController<List<TransactionItem>>)>[];

  @override
  Stream<List<TransactionItem>> watch(
    TransactionFilter filter, {
    required int limit,
  }) {
    final answer = StreamController<List<TransactionItem>>();
    addTearDown(() => unawaited(answer.close()));
    requests.add((filter.text, limit, answer));
    return answer.stream;
  }

  @override
  Future<List<TransactionItem>> list(
    TransactionFilter filter, {
    required int limit,
  }) => throw UnimplementedError();
  @override
  Future<List<AccountHistoryItem>> history(
    String accountId, {
    required int limit,
  }) => throw UnimplementedError();
  @override
  Future<Transaction?> find(String id) => throw UnimplementedError();
  @override
  Future<String?> lastUsedAccountId() => throw UnimplementedError();
  @override
  Future<Set<String>> photoNames() => throw UnimplementedError();
  @override
  Future<Result<void>> save(Transaction transaction) =>
      throw UnimplementedError();
  @override
  Future<Result<Transaction>> delete(String id) => throw UnimplementedError();
}

void main() {
  void type(TransactionsBloc bloc, String text) => bloc.add(
    TransactionsRequested(TransactionFilter(text: text), isTyping: true),
  );

  test('B4: only the last typed text is searched', () {
    fakeAsync((time) {
      final repository = _Repository();
      final bloc = TransactionsBloc(repository);
      type(bloc, 't');
      time.elapse(const Duration(milliseconds: 100));
      type(bloc, 'te');
      time.elapse(const Duration(milliseconds: 299));
      expect(repository.requests, isEmpty);
      time.elapse(const Duration(milliseconds: 1));
      expect(repository.requests.map((r) => r.$1), ['te']);
      unawaited(bloc.close());
      time.flushMicrotasks();
    });
  });

  test('an old answer never replaces a newer one', () async {
    final repository = _Repository();
    final bloc = TransactionsBloc(repository)
      ..add(const TransactionsRequested(TransactionFilter(text: 'old')));
    await pumpEventQueue();
    bloc.add(const TransactionsRequested(TransactionFilter(text: 'new')));
    await pumpEventQueue();
    final [(_, _, old), (_, _, latest)] = repository.requests;
    expect(old.hasListener, isFalse);
    latest.add(const []);
    old.add(const []);
    await pumpEventQueue();
    expect(bloc.state.filter.text, 'new');
    await bloc.close();
    expect(latest.hasListener, isFalse);
  });

  test('W8: a problem while reading is reported and shown', () async {
    final before = FlutterError.onError;
    final reported = <Object>[];
    FlutterError.onError = (details) => reported.add(details.exception);
    addTearDown(() => FlutterError.onError = before);
    final repository = _Repository();
    final bloc = TransactionsBloc(repository)
      ..add(const TransactionsRequested(TransactionFilter()));
    await pumpEventQueue();
    repository.requests.single.$3.addError('damaged');
    await pumpEventQueue();
    expect(bloc.state.list, isA<LoadFailed<List<TransactionItem>>>());
    expect(reported, ['damaged']);
    await bloc.close();
  });
}
