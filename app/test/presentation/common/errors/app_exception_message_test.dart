import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/l10n/generated/app_localizations.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_exception_message.dart';

/// One instance of every AppException subtype. Extend when adding a subtype.
const _allExceptions = <AppException>[
  ArchiveCorrupt(archivePath: 'a.jar'),
  UnsupportedArchive(archivePath: 'b.zip'),
  PathTraversalRejected(entryName: '../evil'),
  NestingTooDeep(archivePath: 'deep.jar', maxDepth: 10),
  ChecksumMismatch(entryPath: 'a.jar!/A.class'),
  ArchiveChanged(archivePath: 'c.jar'),
  ClassFileCorrupt(entryPath: 'a.jar!/A.class'),
  EntryWriteFailed(entryPath: 'a.jar!/B.class'),
  JavaNotFound(),
  JavaTooOld(foundVersion: 11, requiredVersion: 17),
  DecompilerFailed(className: 'com.acme.Foo'),
  DecompilerTimeout(className: 'com.acme.Bar', timeout: Duration(seconds: 30)),
  DecompilerUnavailable(),
  DisassemblerUnavailable(),
  DisassemblerFailed(className: 'com.acme.Foo'),
  WorkspaceLocked(workspacePath: '/ws'),
  WorkspaceSchemaMismatch(foundVersion: 1, expectedVersion: 2),
  WorkspaceNotFound(workspacePath: '/ws'),
  WorkspaceCorrupt(workspacePath: '/ws'),
  WorkspaceDirectoryNotEmpty(workspacePath: '/ws'),
  WorkspaceOverlapsInput(workspacePath: '/in/ws', inputPath: '/in'),
  InputNotFound(inputPath: '/missing.jar'),
  StorageFull(),
  PermissionDenied(path: '/root'),
  Unexpected(),
];

void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    group('locale ${locale.languageCode}', () {
      final l10n = lookupAppLocalizations(locale);

      for (final exception in _allExceptions) {
        test('${exception.runtimeType} has a non-empty message', () {
          expect(appExceptionMessage(exception, l10n), isNotEmpty);
        });
      }

      test('placeholders are filled in', () {
        expect(appExceptionMessage(const JavaTooOld(foundVersion: 11, requiredVersion: 17), l10n), contains('11'));
        expect(appExceptionMessage(const ArchiveCorrupt(archivePath: 'x/y.jar'), l10n), contains('x/y.jar'));
        final overlap = appExceptionMessage(
          const WorkspaceOverlapsInput(workspacePath: '/in/ws', inputPath: '/in'),
          l10n,
        );
        expect(overlap, allOf(contains('/in/ws'), contains('/in')));
      });
    });
  }

  test('non-AppException errors get the generic message', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(appExceptionMessage(StateError('boom'), l10n), l10n.errorUnexpected);
  });
}
