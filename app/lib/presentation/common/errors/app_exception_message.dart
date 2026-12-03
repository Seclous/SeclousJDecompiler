import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/common/errors/exception_mapper.dart';
import 'package:seclous_jdecompiler/l10n/generated/app_localizations.dart';

/// Localized, user-facing message for any error.
///
/// The switch is exhaustive over the sealed [AppException]; a new subtype doesn't compile
/// until it gets a message here.
String appExceptionMessage(Object error, AppLocalizations l10n) {
  final exception = ExceptionMapper.map(error);
  return switch (exception) {
    ArchiveCorrupt(:final archivePath) => l10n.errorArchiveCorrupt(archivePath),
    UnsupportedArchive(:final archivePath) => l10n.errorUnsupportedArchive(archivePath),
    PathTraversalRejected(:final entryName) => l10n.errorPathTraversalRejected(entryName),
    NestingTooDeep(:final archivePath, :final maxDepth) => l10n.errorNestingTooDeep(archivePath, maxDepth),
    ChecksumMismatch(:final entryPath) => l10n.errorChecksumMismatch(entryPath),
    ArchiveChanged(:final archivePath) => l10n.errorArchiveChanged(archivePath),
    EntryWriteFailed(:final entryPath) => l10n.errorEntryWriteFailed(entryPath),
    ClassFileCorrupt(:final entryPath) => l10n.errorClassFileCorrupt(entryPath),
    JavaNotFound() => l10n.errorJavaNotFound,
    JavaTooOld(:final foundVersion, :final requiredVersion) => l10n.errorJavaTooOld(foundVersion, requiredVersion),
    DecompilerFailed(:final className) => l10n.errorDecompilerFailed(className),
    DecompilerTimeout(:final className, :final timeout) => l10n.errorDecompilerTimeout(className, timeout.inSeconds),
    DecompilerUnavailable() => l10n.errorDecompilerUnavailable,
    DisassemblerUnavailable() => l10n.errorDisassemblerUnavailable,
    DisassemblerFailed(:final className) => l10n.errorDisassemblerFailed(className),
    WorkspaceLocked(:final workspacePath) => l10n.errorWorkspaceLocked(workspacePath),
    WorkspaceSchemaMismatch(:final foundVersion, :final expectedVersion) => l10n.errorWorkspaceSchemaMismatch(
      foundVersion,
      expectedVersion,
    ),
    WorkspaceNotFound(:final workspacePath) => l10n.errorWorkspaceNotFound(workspacePath),
    WorkspaceCorrupt(:final workspacePath) => l10n.errorWorkspaceCorrupt(workspacePath),
    WorkspaceDirectoryNotEmpty(:final workspacePath) => l10n.errorWorkspaceDirectoryNotEmpty(workspacePath),
    WorkspaceOverlapsInput(:final workspacePath, :final inputPath) => l10n.errorWorkspaceOverlapsInput(
      workspacePath,
      inputPath,
    ),
    InputNotFound(:final inputPath) => l10n.errorInputNotFound(inputPath),
    StorageFull() => l10n.errorStorageFull,
    PermissionDenied(:final path) => l10n.errorPermissionDenied(path),
    Unexpected() => l10n.errorUnexpected,
  };
}
