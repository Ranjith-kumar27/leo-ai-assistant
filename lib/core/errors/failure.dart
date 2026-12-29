import 'package:equatable/equatable.dart';

/// Domain-layer failure representation returned inside [Result].
sealed class Failure extends Equatable {
  const Failure({required this.message, this.code});

  final String message;
  final String? code;

  @override
  List<Object?> get props => <Object?>[message, code];
}

final class NetworkFailure extends Failure {
  const NetworkFailure({
    required super.message,
    super.code = 'NETWORK_ERROR',
    this.statusCode,
  });

  final int? statusCode;

  @override
  List<Object?> get props => <Object?>[message, code, statusCode];
}

final class AuthFailure extends Failure {
  const AuthFailure({required super.message, super.code = 'AUTH_ERROR'});
}

final class RateLimitFailure extends Failure {
  const RateLimitFailure({required super.message, super.code = 'RATE_LIMITED'});
}

final class ValidationFailure extends Failure {
  const ValidationFailure({
    required super.message,
    super.code = 'VALIDATION_ERROR',
  });
}

final class StorageFailure extends Failure {
  const StorageFailure({required super.message, super.code = 'STORAGE_ERROR'});
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure({
    required super.message,
    super.code = 'UNEXPECTED_ERROR',
  });
}
