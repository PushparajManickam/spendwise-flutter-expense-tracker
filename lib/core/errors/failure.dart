/// Something that can go wrong on a good day, and that the user can do
/// something about. It says what happened. The screen chooses the words.
sealed class const Failure();

/// The form has to be corrected first. Every [problems] entry belongs to a
/// field.
final class const InvalidInput(final Set<Enum> problems) extends Failure;

/// The name is taken.
final class const AlreadyExists() extends Failure;

/// Something else still needs this record.
final class const StillInUse() extends Failure;

/// The phone has no space left.
final class const StorageFull() extends Failure;

/// Any other database error.
final class const StorageFailed() extends Failure;

/// The camera or the gallery did not give a photo.
final class const PhotoFailed() extends Failure;

enum FileProblem {
  /// The chosen place could not be read or written.
  unreachable,
  notABackup,
  passwordNeeded,
  wrongPassword,
  damaged,

  /// Made by a newer version of the app.
  tooNew,
  notATable,
}

/// A file that the user chose cannot be used. Nothing was changed.
final class const BadFile(final FileProblem problem) extends Failure;

/// The phone refused to keep the PIN.
final class const PinNotStored() extends Failure;
