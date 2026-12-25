import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// What a page has of its data. Exactly one of the three.
sealed class const Load<T>() extends Equatable {
  @override
  List<Object?> get props => [];
}

final class const Loading<T>() extends Load<T>;

final class const LoadFailed<T>() extends Load<T>;

final class const Ready<T>(final T value) extends Load<T> {
  @override
  List<Object?> get props => [value];
}

/// Follows a stream of the database: loading, ready, or failed with a way to
/// try again. The simple pages need nothing else.
abstract class WatchCubit<T> extends Cubit<Load<T>> {
  new() : super(Loading<T>()) {
    follow();
  }

  StreamSubscription<T>? _running;

  @protected
  Stream<T> open();

  /// Starts [open] again, for example with another month. What is on the
  /// screen stays there until the new data comes.
  void follow() {
    // Ends at once. Nothing of the old month can arrive after the new one.
    unawaited(_running?.cancel());
    _running = open().listen(
      (value) => emit(Ready(value)),
      onError: (Object error, StackTrace stack) {
        // A bug, or a damaged file. The handler of the app writes it down.
        FlutterError.reportError(
          FlutterErrorDetails(exception: error, stack: stack),
        );
        emit(LoadFailed<T>());
      },
    );
  }

  void tryAgain() {
    emit(Loading<T>());
    follow();
  }

  @override
  Future<void> close() async {
    await _running?.cancel();
    await super.close();
  }
}
