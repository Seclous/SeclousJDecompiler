import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/common/errors/exception_mapper.dart';

/// Collects errors that nobody handled (global handlers) and broadcasts them, mapped, to the UI.
final class ErrorReporter {
  final _controller = StreamController<AppException>.broadcast();

  /// Mapped errors for the UI (the app shell shows them as SnackBars).
  Stream<AppException> get errors => _controller.stream;

  void report(Object error, StackTrace stackTrace) {
    final mapped = ExceptionMapper.map(error, stackTrace);
    developer.log('Unhandled error', name: 'seclous_jdecompiler', error: error, stackTrace: stackTrace);
    if (!_controller.isClosed) _controller.add(mapped);
  }

  Future<void> dispose() => _controller.close();
}

final errorReporterProvider = Provider<ErrorReporter>((Ref ref) {
  final reporter = ErrorReporter();
  ref.onDispose(reporter.dispose);
  return reporter;
});
