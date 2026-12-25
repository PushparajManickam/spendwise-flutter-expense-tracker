import 'dart:developer';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/isolate.dart';
import 'package:drift/native.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';

/// The only place where a database error becomes a [Failure].
///
/// The log gets the number of the error only. The full message could contain
/// a note or an amount.
///
/// A `batch` needs a `transaction` around it. Alone, Drift loses the reason
/// when the phone is full.
Future<Result<T>> guard<T>(Future<T> Function() write) async {
  try {
    return Ok(await write());
  } on FileSystemException catch (error, stack) {
    final code = error.osError?.errorCode;
    log('File error $code', stackTrace: stack);
    return Err(code == 28 ? const StorageFull() : const StorageFailed());
  } on Exception catch (error, stack) {
    final cause = _unwrap(error);
    final code = cause is SqliteException ? cause.extendedResultCode : null;
    log('Database error $code', stackTrace: stack);
    return Err(switch (code) {
      13 => const StorageFull(), // SQLITE_FULL
      2067 => const AlreadyExists(), // SQLITE_CONSTRAINT_UNIQUE
      1811 => const StillInUse(), // ON DELETE RESTRICT
      _ => const StorageFailed(),
    });
  }
}

/// The error of SQLite itself. The background isolate wraps it, and so does a
/// database transaction that SQLite has already taken back.
Object _unwrap(Object error) => switch (error) {
  DriftRemoteException(:final remoteCause) => _unwrap(remoteCause),
  CouldNotRollBackException(:final cause) => _unwrap(cause),
  _ => error,
};
