/// Something that can go wrong on a good day, and that the user can do
/// something about. It says what happened. The screen chooses the words.
sealed class const Failure();

/// The name is taken.
final class const AlreadyExists() extends Failure;

/// Something else still needs this record.
final class const StillInUse() extends Failure;

/// The phone has no space left.
final class const StorageFull() extends Failure;

/// Any other database error.
final class const StorageFailed() extends Failure;
