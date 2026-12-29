import 'package:leo_ai_assistant/core/errors/failure.dart';

/// Functional discriminated union representing either a value or a [Failure].
sealed class Result<T> {
  const Result();

  bool get isSuccess => this is Success<T>;
  bool get isFailure => this is Err<T>;

  T? get valueOrNull => switch (this) {
    Success<T>(value: final value) => value,
    Err<T>() => null,
  };

  Failure? get failureOrNull => switch (this) {
    Success<T>() => null,
    Err<T>(failure: final failure) => failure,
  };

  R fold<R>({
    required R Function(T value) onSuccess,
    required R Function(Failure failure) onFailure,
  }) {
    return switch (this) {
      Success<T>(value: final value) => onSuccess(value),
      Err<T>(failure: final failure) => onFailure(failure),
    };
  }

  Result<R> map<R>(R Function(T value) transform) {
    return switch (this) {
      Success<T>(value: final value) => Success<R>(transform(value)),
      Err<T>(failure: final failure) => Err<R>(failure),
    };
  }

  T getOrElse(T Function(Failure failure) fallback) {
    return switch (this) {
      Success<T>(value: final value) => value,
      Err<T>(failure: final failure) => fallback(failure),
    };
  }
}

final class Success<T> extends Result<T> {
  const Success(this.value);

  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);

  final Failure failure;
}
