import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/common/errors/exception_mapper.dart';
import 'package:seclous_jdecompiler/core/common/errors/guard_exceptions.dart';
import 'package:sqlite3/sqlite3.dart' show SqliteException;

FileSystemException _fsError(int code) => FileSystemException('failed', '/some/path', OSError('os error', code));

void main() {
  group('ExceptionMapper.map', () {
    test('passes AppExceptions through unchanged', () {
      const original = JavaNotFound();
      expect(ExceptionMapper.map(original), same(original));
    });

    test('maps unknown errors to Unexpected and keeps the cause', () {
      final error = StateError('boom');
      final mapped = ExceptionMapper.map(error);
      expect(mapped, isA<Unexpected>());
      expect(mapped.cause, same(error));
    });

    group('on Windows', () {
      test('maps ERROR_DISK_FULL to StorageFull', () {
        expect(ExceptionMapper.map(_fsError(112), null, true), isA<StorageFull>());
      });

      test('maps ERROR_ACCESS_DENIED to PermissionDenied with path', () {
        final mapped = ExceptionMapper.map(_fsError(5), null, true);
        expect(mapped, isA<PermissionDenied>().having((e) => e.path, 'path', '/some/path'));
      });
    });

    group('SqliteException', () {
      test('maps SQLITE_FULL (incl. extended codes) to StorageFull', () {
        expect(ExceptionMapper.map(SqliteException(extendedResultCode: 13, message: 'full')), isA<StorageFull>());
        expect(
          ExceptionMapper.map(SqliteException(extendedResultCode: 13 | (1 << 8), message: 'full')),
          isA<StorageFull>(),
        );
      });

      test('maps other codes to Unexpected', () {
        final error = SqliteException(extendedResultCode: 1, message: 'error');
        expect(ExceptionMapper.map(error), isA<Unexpected>().having((e) => e.cause, 'cause', same(error)));
      });
    });

    group('on POSIX', () {
      test('maps ENOSPC to StorageFull', () {
        expect(ExceptionMapper.map(_fsError(28), null, false), isA<StorageFull>());
      });

      test('maps EACCES to PermissionDenied', () {
        expect(ExceptionMapper.map(_fsError(13), null, false), isA<PermissionDenied>());
      });

      test('does not treat code 5 (EIO) as access denied', () {
        expect(ExceptionMapper.map(_fsError(5), null, false), isA<Unexpected>());
      });
    });

    test('maps FileSystemException without OS error to Unexpected', () {
      expect(ExceptionMapper.map(const FileSystemException('x')), isA<Unexpected>());
    });
  });

  group('guardExceptions', () {
    test('returns the value of a successful body', () async {
      expect(await guardExceptions(() async => 42), 42);
    });

    test('rethrows errors as AppException', () async {
      await expectLater(guardExceptions<void>(() async => throw StateError('boom')), throwsA(isA<Unexpected>()));
    });
  });
}
