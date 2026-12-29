import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:leo_ai_assistant/core/errors/app_exception.dart';
import 'package:leo_ai_assistant/core/logging/app_logger.dart';

/// Production HTTP client wrapper with timeouts, bounded exponential backoff
/// retries for transient failures, and typed exception mapping.
final class ApiClient {
  ApiClient({
    required this._httpClient,
    required this._logger,
    this.timeout = const Duration(seconds: 30),
    this.maxRetries = 2,
    this.baseRetryDelay = const Duration(milliseconds: 500),
  });

  final http.Client _httpClient;
  final AppLogger _logger;
  final Duration timeout;
  final int maxRetries;
  final Duration baseRetryDelay;

  /// Performs a JSON POST request and returns the decoded JSON object.
  Future<Map<String, Object?>> postJson({
    required Uri uri,
    required Map<String, String> headers,
    required Map<String, Object?> body,
  }) async {
    final encodedBody = jsonEncode(body);
    final mergedHeaders = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      ...headers,
    };

    var attempt = 0;
    while (true) {
      attempt++;
      try {
        _logger.debug(
          'ApiClient',
          'POST ${uri.host}${uri.path} (attempt $attempt/${maxRetries + 1})',
        );

        final response = await _httpClient
            .post(uri, headers: mergedHeaders, body: encodedBody)
            .timeout(timeout);

        return _handleResponse(response);
      } on TimeoutException catch (error, stackTrace) {
        if (attempt <= maxRetries) {
          await _waitBackoff(attempt);
          continue;
        }
        throw TimeoutAppException(cause: error, stackTrace: stackTrace);
      } on SocketException catch (error, stackTrace) {
        if (attempt <= maxRetries) {
          await _waitBackoff(attempt);
          continue;
        }
        throw NetworkException(
          message: 'No internet connection. Switch to Leo Local or try again.',
          cause: error,
          stackTrace: stackTrace,
        );
      } on http.ClientException catch (error, stackTrace) {
        if (attempt <= maxRetries) {
          await _waitBackoff(attempt);
          continue;
        }
        throw NetworkException(
          message: 'Network request failed. Please check your connection.',
          cause: error,
          stackTrace: stackTrace,
        );
      } on RateLimitException catch (error) {
        if (attempt <= maxRetries) {
          await _waitBackoff(attempt, overrideDelay: error.retryAfter);
          continue;
        }
        rethrow;
      } on AiProviderException catch (error) {
        final status = error.statusCode ?? 0;
        if (status >= 500 && attempt <= maxRetries) {
          await _waitBackoff(attempt);
          continue;
        }
        rethrow;
      }
    }
  }

  /// Performs a Server-Sent Events (SSE) JSON POST request and yields each
  /// non-empty `data:` payload line (excluding the terminal `[DONE]` marker).
  Stream<String> postSse({
    required Uri uri,
    required Map<String, String> headers,
    required Map<String, Object?> body,
  }) async* {
    final request = http.Request('POST', uri)
      ..headers.addAll(<String, String>{
        'Content-Type': 'application/json',
        'Accept': 'text/event-stream',
        ...headers,
      })
      ..body = jsonEncode(body);

    _logger.debug('ApiClient', 'SSE POST ${uri.host}${uri.path}');

    http.StreamedResponse streamed;
    try {
      streamed = await _httpClient.send(request).timeout(timeout);
    } on TimeoutException catch (error, stackTrace) {
      throw TimeoutAppException(cause: error, stackTrace: stackTrace);
    } on SocketException catch (error, stackTrace) {
      throw NetworkException(
        message: 'No internet connection. Switch to Leo Local or try again.',
        cause: error,
        stackTrace: stackTrace,
      );
    } on http.ClientException catch (error, stackTrace) {
      throw NetworkException(
        message: 'Network request failed. Please check your connection.',
        cause: error,
        stackTrace: stackTrace,
      );
    }

    final status = streamed.statusCode;
    if (status < 200 || status >= 300) {
      final errorBody = await streamed.stream.bytesToString();
      _throwForErrorStatus(
        status: status,
        body: errorBody,
        headers: streamed.headers,
      );
    }

    try {
      final lines = streamed.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter());
      await for (final line in lines.timeout(timeout)) {
        final trimmed = line.trim();
        if (!trimmed.startsWith('data:')) continue;
        final payload = trimmed.substring(5).trim();
        if (payload.isEmpty || payload == '[DONE]') continue;
        yield payload;
      }
    } on TimeoutException catch (error, stackTrace) {
      throw TimeoutAppException(cause: error, stackTrace: stackTrace);
    } on SocketException catch (error, stackTrace) {
      throw NetworkException(
        message: 'Connection interrupted while streaming response.',
        cause: error,
        stackTrace: stackTrace,
      );
    } on http.ClientException catch (error, stackTrace) {
      throw NetworkException(
        message: 'Stream interrupted. Please try again.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  Map<String, Object?> _handleResponse(http.Response response) {
    final status = response.statusCode;

    if (status >= 200 && status < 300) {
      if (response.body.isEmpty) {
        return <String, Object?>{};
      }
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, Object?>) {
        return decoded;
      }
      if (decoded is Map) {
        return decoded.cast<String, Object?>();
      }
      throw const AiProviderException(
        message: 'Unexpected response format received from AI service.',
      );
    }

    _throwForErrorStatus(
      status: status,
      body: response.body,
      headers: response.headers,
    );
  }

  Never _throwForErrorStatus({
    required int status,
    required String body,
    required Map<String, String> headers,
  }) {
    final errorMessage = _extractErrorMessage(body);

    if (status == 401 || status == 403) {
      throw UnauthorizedException(
        message:
            errorMessage ??
            'Authentication failed. Verify your API key in Settings.',
      );
    }

    if (status == 429) {
      final retryHeader = headers['retry-after'];
      final retrySeconds = retryHeader != null
          ? int.tryParse(retryHeader)
          : null;
      throw RateLimitException(
        message:
            errorMessage ??
            'Rate limit reached. Please wait a moment and try again.',
        retryAfter: retrySeconds != null
            ? Duration(seconds: retrySeconds.clamp(1, 10))
            : null,
      );
    }

    throw AiProviderException(
      message: errorMessage ?? 'AI service returned HTTP $status.',
      statusCode: status,
    );
  }

  String? _extractErrorMessage(String body) {
    if (body.isEmpty) return null;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) {
        final error = decoded['error'];
        if (error is Map && error['message'] is String) {
          return AppLogger.redact(error['message'] as String);
        }
        if (error is String && error.isNotEmpty) {
          return AppLogger.redact(error);
        }
        if (decoded['message'] is String) {
          return AppLogger.redact(decoded['message'] as String);
        }
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> _waitBackoff(int attempt, {Duration? overrideDelay}) async {
    final multiplier = 1 << (attempt - 1);
    final delay = overrideDelay ?? baseRetryDelay * multiplier;
    _logger.warning(
      'ApiClient',
      'Transient failure; retrying in ${delay.inMilliseconds}ms.',
    );
    await Future<void>.delayed(delay);
  }

  void dispose() => _httpClient.close();
}
