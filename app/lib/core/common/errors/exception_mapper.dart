import 'dart:io';

import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:sqlite3/sqlite3.dart' show SqliteException;

/// The single place that knows about low-level exception types.
///
/// Everything that leaves the data layer goes through [map] (usually via `guardExceptions`).
abstract final class ExceptionMapper {
  // Windows system error codes.
  static const _winAccessDenied = {5}; // ERROR_ACCESS_DENIED
  static const _winDiskFull = {39, 112}; // ERROR_HANDLE_DISK_FULL, ERROR_DISK_FULL

  // POSIX errno values.
  static const _posixAccessDenied = {1, 13}; // EPERM, EACCES
  static const _posixDiskFull = {28}; // ENOSPC

  static const _sqliteFull = 13; // SQLITE_FULL

  /// Maps any [error] to an [AppException]. [AppException]s are passed through unchanged.
  ///
  /// [isWindows] defaults to the current platform and only exists to make tests deterministic.
  static AppException map(Object error, [StackTrace? stackTrace, bool? isWindows]) {
    return switch (error) {
      final AppException appException => appException,
      final FileSystemException e => _mapFileSystem(e, stackTrace, isWindows ?? Platform.isWindows),
      final SqliteException e => _mapSqlite(e, stackTrace),
      _ => Unexpected(cause: error, stackTrace: stackTrace),
    };
  }

  /// `true` if [e] means the disk is full (for services that must abort instead of recording a finding).
  static bool isDiskFull(FileSystemException e, [bool? isWindows]) =>
      ((isWindows ?? Platform.isWindows) ? _winDiskFull : _posixDiskFull).contains(e.osError?.errorCode);

  static AppException _mapSqlite(SqliteException e, StackTrace? stackTrace) {
    // The primary result code is the low byte of the extended code.
    if (e.extendedResultCode & 0xff == _sqliteFull) return StorageFull(cause: e, stackTrace: stackTrace);
    return Unexpected(cause: e, stackTrace: stackTrace);
  }

  static AppException _mapFileSystem(FileSystemException e, StackTrace? stackTrace, bool isWindows) {
    final code = e.osError?.errorCode;
    final accessDenied = isWindows ? _winAccessDenied : _posixAccessDenied;
    final diskFull = isWindows ? _winDiskFull : _posixDiskFull;

    if (diskFull.contains(code)) return StorageFull(cause: e, stackTrace: stackTrace);
    if (accessDenied.contains(code)) return PermissionDenied(path: e.path ?? '', cause: e, stackTrace: stackTrace);
    return Unexpected(cause: e, stackTrace: stackTrace);
  }
}
