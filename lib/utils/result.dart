/// Utility type representing the outcome of an operation as [Ok] or [Error].
sealed class Result<T> {
  const Result();

  /// Creates a successful [Result] containing [value].
  const factory Result.ok(T value) = Ok._;

  /// Creates a failed [Result] containing [error].
  const factory Result.error(Exception error) = Error._;
}

/// Successful [Result] holding a [value].
final class Ok<T> extends Result<T> {
  const Ok._(this.value);

  final T value;

  @override
  String toString() => 'Result<$T>.ok($value)';
}

/// Failed [Result] holding an [error].
final class Error<T> extends Result<T> {
  const Error._(this.error);

  final Exception error;

  @override
  String toString() => 'Result<$T>.error($error)';
}
