import 'dart:async';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/services/file_dialog.dart';
import 'package:spendwise/features/backup/domain/backup_repository.dart';
import 'package:spendwise/features/backup/domain/entry_exchange.dart';
import 'package:spendwise/shared/models/date_range.dart';

final class const BackupState({final bool isBusy = false, final DateTime? last})
    extends Equatable {
  @override
  List<Object?> get props => [isBusy, last];
}

/// Files that leave the app and come back. The page asks the questions
/// between the steps.
class BackupCubit(
  final BackupRepository _backups,
  final EntryExchange _exchange,
  final FileDialog _files,
) extends Cubit<BackupState> {
  this : super(const BackupState()) {
    _watching = _backups.watchLast().listen(
      (last) => emit(BackupState(isBusy: state.isBusy, last: last)),
    );
  }

  late final StreamSubscription<void> _watching;

  /// False when the user gave up in the dialog of the phone.
  Future<Result<bool>> save({String? password}) => _busy(() async {
    final saved = await _give(await _backups.create(password: password));
    if (saved case Ok(value: true)) await _backups.markSaved();
    return saved;
  });

  Future<Result<bool>> export(DateRange? dates) =>
      _busy(() async => await _give(await _exchange.write(dates)));

  Future<Result<bool>> _give(Result<File> made) async => switch (made) {
    Ok(value: final file) => await _files.save(file),
    Err(:final failure) => Err(failure),
  };

  Future<Result<File?>> choose() => _files.open();

  Future<Result<OpenedBackup>> open(File file, {String? password}) =>
      _busy(() => _backups.open(file, password: password), cleanUp: false);

  Future<DataSummary> current() => _backups.current();

  Future<Result<void>> restore(OpenedBackup backup) =>
      _busy(() => _backups.restore(backup));

  /// Deletes what was unpacked, and the copy of the chosen file.
  Future<void> discard(File chosen) async {
    if (chosen.existsSync()) await chosen.delete();
    await _backups.cleanUp();
  }

  Future<Result<T>> _busy<T>(
    Future<Result<T>> Function() work, {
    bool cleanUp = true,
  }) async {
    emit(BackupState(isBusy: true, last: state.last));
    final result = await work();
    if (cleanUp) await _backups.cleanUp();
    if (!isClosed) emit(BackupState(last: state.last));
    return result;
  }

  @override
  Future<void> close() async {
    await _watching.cancel();
    return await super.close();
  }
}
