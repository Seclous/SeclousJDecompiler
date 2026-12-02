import 'package:seclous_jdecompiler/core/common/errors/exception_mapper.dart';

/// Runs [body] and rethrows any error as an `AppException` (keeping the original stack trace).
///
/// Every public repository method in `core/*/data` wraps its body with this, so only
/// `AppException`s cross the data/state boundary.
Future<T> guardExceptions<T>(Future<T> Function() body) async {
  try {
    return await body();
  } catch (error, stackTrace) {
    Error.throwWithStackTrace(ExceptionMapper.map(error, stackTrace), stackTrace);
  }
}
