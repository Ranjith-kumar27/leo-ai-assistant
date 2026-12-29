import 'dart:developer' as developer;

/// Log severity levels for [AppLogger].
enum LogLevel {
  debug(500),
  info(800),
  warning(900),
  error(1000);

  const LogLevel(this.value);
  final int value;
}

/// Structured logger that redacts likely API keys/tokens before emitting logs.
final class AppLogger {
  AppLogger({required this.enabled, this.minLevel = LogLevel.debug});

  final bool enabled;
  final LogLevel minLevel;

  static final List<RegExp> _secretPatterns = <RegExp>[
    RegExp(r'sk-[A-Za-z0-9_-]{12,}'),
    RegExp(r'AIza[A-Za-z0-9_-]{20,}'),
    RegExp(r'Bearer\s+[A-Za-z0-9._-]+', caseSensitive: false),
  ];

  void debug(String tag, String message) => _log(LogLevel.debug, tag, message);

  void info(String tag, String message) => _log(LogLevel.info, tag, message);

  void warning(
    String tag,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) => _log(
    LogLevel.warning,
    tag,
    message,
    error: error,
    stackTrace: stackTrace,
  );

  void error(
    String tag,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) =>
      _log(LogLevel.error, tag, message, error: error, stackTrace: stackTrace);

  /// Redacts known secret formats so credentials never appear in logs.
  static String redact(String input) {
    var sanitized = input;
    for (final pattern in _secretPatterns) {
      sanitized = sanitized.replaceAll(pattern, '[REDACTED]');
    }
    return sanitized;
  }

  void _log(
    LogLevel level,
    String tag,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (!enabled && level.value < LogLevel.error.value) {
      return;
    }
    if (level.value < minLevel.value) {
      return;
    }

    developer.log(
      redact(message),
      name: 'Leo.$tag',
      level: level.value,
      error: error != null ? redact(error.toString()) : null,
      stackTrace: stackTrace,
    );
  }
}
