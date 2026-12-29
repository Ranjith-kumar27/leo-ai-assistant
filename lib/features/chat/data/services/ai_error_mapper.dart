import 'package:leo_ai_assistant/core/errors/app_exception.dart';
import 'package:leo_ai_assistant/core/errors/failure.dart';

/// Maps infrastructure exceptions to clean domain-layer [Failure] objects.
abstract final class AiErrorMapper {
  static Failure map(Object error) {
    if (error is UnauthorizedException) {
      return AuthFailure(message: error.message);
    }
    if (error is RateLimitException) {
      return RateLimitFailure(message: error.message);
    }
    if (error is TimeoutAppException) {
      return NetworkFailure(message: error.message, code: 'TIMEOUT');
    }
    if (error is NetworkException) {
      return NetworkFailure(
        message: error.message,
        statusCode: error.statusCode,
      );
    }
    if (error is AiProviderException) {
      return NetworkFailure(
        message: error.message,
        code: 'AI_PROVIDER_ERROR',
        statusCode: error.statusCode,
      );
    }
    if (error is ValidationException) {
      return ValidationFailure(message: error.message);
    }
    if (error is StorageException) {
      return StorageFailure(message: error.message);
    }
    return const UnexpectedFailure(
      message: 'Something went wrong while contacting Leo. Please try again.',
    );
  }
}
