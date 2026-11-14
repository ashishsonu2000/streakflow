import 'package:flutter/foundation.dart';

/// Thin wrapper around [debugPrint] that is a no-op in release builds.
///
/// `debugPrint` alone still prints in release mode (it only throttles
/// output), so call sites that want development-only diagnostics
/// should go through here instead of calling `debugPrint` directly.
class AppLogger {
  const AppLogger._();

  static void log(String message) {
    if (kDebugMode) {
      debugPrint(message);
    }
  }

  /// Also prints in release builds (visible in `adb logcat`). For rare,
  /// low-volume events that can't be debugged any other way, such as
  /// work done in a background isolate. Never log personal data here.
  static void always(String message) {
    debugPrint(message);
  }
}
