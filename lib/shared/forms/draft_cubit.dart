import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';

enum DraftStatus {
  loading,

  /// Reading failed. The user can try again.
  loadFailed,

  /// What should be edited does not exist (any more).
  missing,
  editing,
  saving,
  saved,
  deleted,
}

/// The state of every form. [D] is what the user typed. It may be incomplete
/// or wrong.
final class const DraftState<D extends Object>({
  final DraftStatus status = DraftStatus.loading,
  final D? draft,

  /// What the form began with.
  final D? first,
  final Failure? failure,

  /// Goes up when a form starts again for the next entry.
  final int round = 0,
}) extends Equatable {
  bool get isChanged => draft != first;

  bool get isDone =>
      status == DraftStatus.saved || status == DraftStatus.deleted;

  Set<Enum> get problems => switch (failure) {
    InvalidInput(:final problems) => problems,
    _ => const {},
  };

  DraftState<D> _next(DraftStatus status, {D? draft, Failure? failure}) =>
      DraftState(
        status: status,
        draft: draft ?? this.draft,
        first: first,
        failure: failure,
        round: round,
      );

  @override
  List<Object?> get props => [status, draft, first, failure, round];
}

/// A form: it loads a draft, takes changes and saves once.
abstract class DraftCubit<D extends Object> extends Cubit<DraftState<D>> {
  new() : super(DraftState<D>()) {
    unawaited(_load());
  }

  /// The draft to begin with. Null if there is nothing to edit.
  @protected
  Future<D?> load();

  /// The problems of a draft. Empty means that it can be saved.
  @protected
  Set<Enum> check(D draft);

  @protected
  Future<Result<void>> save(D draft);

  Future<void> _load() async {
    final D? draft;
    try {
      draft = await load();
    } on Object catch (error, stack) {
      // A bug, or a damaged file. The handler of the app writes it down.
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stack),
      );
      if (!isClosed) emit(DraftState(status: DraftStatus.loadFailed));
      return;
    }
    if (isClosed) return;
    emit(
      draft == null
          ? DraftState(status: DraftStatus.missing)
          : DraftState(status: DraftStatus.editing, draft: draft, first: draft),
    );
  }

  void tryAgain() {
    emit(DraftState());
    unawaited(_load());
  }

  void change(D draft) {
    if (state.status != DraftStatus.editing) return;
    // After the first try, a message disappears as soon as its field is right.
    final problems = state.problems.isEmpty ? const <Enum>{} : check(draft);
    emit(
      state._next(
        DraftStatus.editing,
        draft: draft,
        failure: problems.isEmpty ? null : InvalidInput(problems),
      ),
    );
  }

  /// With [then], the form stays open and goes on with that draft.
  Future<void> submit({D? then}) => run(
    () => save(state.draft!),
    next: then == null
        ? null
        : DraftState(
            status: DraftStatus.editing,
            draft: then,
            first: then,
            round: state.round + 1,
          ),
  );

  /// Reports a problem that has nothing to do with saving.
  @protected
  void report(Failure failure) {
    // Without this, a second failure would equal the first.
    emit(state._next(state.status));
    emit(state._next(state.status, failure: failure));
  }

  /// Runs one change, and then shows [next] or [done]. If it fails, everything
  /// typed is still there.
  @protected
  Future<void> run(
    Future<Result<void>> Function() change, {
    DraftStatus done = DraftStatus.saved,
    DraftState<D>? next,
  }) async {
    if (state.status != DraftStatus.editing) return; // A second tap.
    emit(state._next(DraftStatus.saving));
    Result<void> result;
    try {
      result = await change();
    } on Object catch (error, stack) {
      // A bug, or a damaged file. Without this, "Save" would never come back.
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stack),
      );
      result = const Err(StorageFailed());
    }
    if (isClosed) return;
    emit(switch (result) {
      Ok() => next ?? state._next(done),
      Err(:final failure) => state._next(DraftStatus.editing, failure: failure),
    });
  }
}
