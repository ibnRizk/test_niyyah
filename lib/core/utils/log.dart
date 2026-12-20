import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

/// Debug-only logging. Never log personal data.
abstract final class Log {
  static final _logger = Logger(level: kDebugMode ? Level.debug : Level.off);

  static void d(String message) => _logger.d(message);
  static void i(String message) => _logger.i(message);
  static void w(String message) => _logger.w(message);
  static void e(String message, [Object? error, StackTrace? stackTrace]) =>
      _logger.e(message, error: error, stackTrace: stackTrace);
}
