import '../errors/app_error_codes.dart';

sealed class Result<T> {
  const Result();

  bool get isSuccess => this is Success<T>;
  bool get isFailure => this is Failure<T>;

  T? get data => switch (this) {
        Success<T> success => success.value,
        Failure<T>() => null,
      };

  /// User-facing failure: `Warning 00002`.
  String? get error => switch (this) {
        Success<T>() => null,
        Failure<T> failure => failure.message,
      };

  factory Result.success(T value) = Success<T>;

  factory Result.failure(String message) => Failure<T>(AppErrors.warningFrom(message));

  factory Result.failureCode(AppErrorCode code) => Failure<T>(AppErrors.warningOf(code));
}

final class Success<T> extends Result<T> {
  final T value;

  const Success(this.value);
}

final class Failure<T> extends Result<T> {
  /// Stored as `Warning 00002`.
  final String message;

  const Failure(this.message);
}
