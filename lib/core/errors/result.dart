import 'package:spendwise/core/errors/failure.dart';

/// The outcome of something that can fail for a reason worth telling. A
/// `switch` over it does not compile until both cases are handled.
sealed class const Result<T>();

final class const Ok<T>(final T value) extends Result<T>;

final class const Err<T>(final Failure failure) extends Result<T>;
