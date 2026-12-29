/// Base class for typed infrastructure and data-layer exceptions.
sealed class AppException implements Exception {
  const AppException({required this.message, this.cause, this.stackTrace});

  final String message;
  final Object? cause;
  final StackTrace? stackTrace;

  @override
  String toString() => '$runtimeType: $message';
}

final class NetworkException extends AppException {
  const NetworkException({
    required super.message,
    this.statusCode,
    super.cause,
    super.stackTrace,
  });

  final int? statusCode;
}

final class TimeoutAppException extends AppException {
  const TimeoutAppException({
    super.message = 'The request timed out. Please try again.',
    super.cause,
    super.stackTrace,
  });
}

final class UnauthorizedException extends AppException {
  const UnauthorizedException({
    super.message = 'Invalid or missing API key. Check your Leo settings.',
    super.cause,
    super.stackTrace,
  });
}

final class RateLimitException extends AppException {
  const RateLimitException({
    super.message = 'Rate limit reached. Please wait a moment and try again.',
    this.retryAfter,
    super.cause,
    super.stackTrace,
  });

  final Duration? retryAfter;
}

final class StorageException extends AppException {
  const StorageException({
    required super.message,
    super.cause,
    super.stackTrace,
  });
}

final class ValidationException extends AppException {
  const ValidationException({
    required super.message,
    super.cause,
    super.stackTrace,
  });
}

final class AiProviderException extends AppException {
  const AiProviderException({
    required super.message,
    this.statusCode,
    super.cause,
    super.stackTrace,
  });

  final int? statusCode;
}
