import 'package:flutter/foundation.dart';
import 'package:seclous_jdecompiler/core/common/errors/error_reporter.dart';

/// Routes every otherwise unhandled error (framework, async, platform) to [reporter].
///
/// Installed once in `main.dart`. Errors handled by ViewModels (`AsyncValue.guard`) never get here.
void installGlobalErrorHandlers(ErrorReporter reporter) {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    reporter.report(details.exception, details.stack ?? StackTrace.empty);
  };

  PlatformDispatcher.instance.onError = (error, stackTrace) {
    reporter.report(error, stackTrace);
    return true; // handled, so the app keeps running
  };
}
