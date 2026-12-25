import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/l10n/app_localizations.dart';

/// What the user reads. There is no `default` on purpose: a new [Failure]
/// without a text does not compile.
String failureText(Failure failure, AppLocalizations texts) =>
    switch (failure) {
      InvalidInput() => texts.failureInvalidInput,
      AlreadyExists() => texts.failureAlreadyExists,
      StillInUse() => texts.failureStillInUse,
      StorageFull() => texts.failureStorageFull,
      StorageFailed() => texts.failureStorageFailed,
      PhotoFailed() => texts.failurePhoto,
      PinNotStored() => texts.failurePinNotStored,
      BadFile(:final problem) => switch (problem) {
        FileProblem.unreachable => texts.fileUnreachable,
        FileProblem.notABackup => texts.fileNotABackup,
        FileProblem.passwordNeeded => texts.filePasswordNeeded,
        FileProblem.wrongPassword => texts.fileWrongPassword,
        FileProblem.damaged => texts.fileDamaged,
        FileProblem.tooNew => texts.fileTooNew,
        FileProblem.notATable => texts.fileNotATable,
      },
    };
