import 'dart:io';

import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/shared/models/calendar_date.dart';

/// What a set of data contains, so that the user can compare two of them.
typedef DataSummary = ({int entries, CalendarDate? first, CalendarDate? last});

/// A backup that was read, checked and brought to the current version. Nothing
/// of it is in use yet.
final class const OpenedBackup({
  required final DateTime madeAt,
  required final DataSummary summary,

  /// The unpacked files.
  required final Directory folder,
});

abstract interface class BackupRepository {
  /// When a backup was last saved, and again after every change.
  Stream<DateTime?> watchLast();

  Future<DataSummary> current();

  /// Writes one file with all data and photos, and reads it once to be sure.
  Future<Result<File>> create({String? password});

  /// The user has put the file somewhere.
  Future<Result<void>> markSaved();

  /// Reads and checks a backup. The data of the app stays as it is.
  Future<Result<OpenedBackup>> open(File file, {String? password});

  /// Replaces all data: completely, or not at all.
  Future<Result<void>> restore(OpenedBackup backup);

  /// Deletes the files that [create] and [open] have left behind.
  Future<void> cleanUp();

  /// Deletes all data and photos, and begins like a new app.
  Future<Result<void>> eraseAll();
}
