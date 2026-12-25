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
    };
