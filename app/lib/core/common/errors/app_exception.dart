/// Base type of every error that leaves the data layer.
///
/// Low-level exceptions (`FileSystemException`, `ProcessException`, …) are converted into
/// subtypes of this sealed class by `ExceptionMapper`. The presentation layer turns each subtype
/// into a localized message with an exhaustive `switch`, so adding a subtype is a compile error
/// until it has a message.
sealed class AppException implements Exception {
  const AppException({this.cause, this.stackTrace});

  /// The original low-level error, if any (for logs and "details" views; never shown raw).
  final Object? cause;
  final StackTrace? stackTrace;

  @override
  String toString() => cause == null ? '$runtimeType' : '$runtimeType: $cause';
}

/// An archive is corrupt, truncated or otherwise unreadable.
final class ArchiveCorrupt extends AppException {
  const ArchiveCorrupt({required this.archivePath, super.cause, super.stackTrace});
  final String archivePath;
}

/// A file looked like an archive but uses a format/feature that is not supported (e.g. encryption).
final class UnsupportedArchive extends AppException {
  const UnsupportedArchive({required this.archivePath, super.cause, super.stackTrace});
  final String archivePath;
}

/// An entry name would escape the extraction directory (zip slip) and was rejected.
final class PathTraversalRejected extends AppException {
  const PathTraversalRejected({required this.entryName, super.cause, super.stackTrace});
  final String entryName;
}

/// An archive is nested deeper than the configured limit.
final class NestingTooDeep extends AppException {
  const NestingTooDeep({required this.archivePath, required this.maxDepth, super.cause, super.stackTrace});
  final String archivePath;
  final int maxDepth;
}

/// An extracted entry's CRC32 or size differs from what its archive declares (the bytes are kept as read).
final class ChecksumMismatch extends AppException {
  const ChecksumMismatch({required this.entryPath, super.cause, super.stackTrace});
  final String entryPath;
}

/// An archive's content changed since the scan (different SHA-256); it needs a rescan.
final class ArchiveChanged extends AppException {
  const ArchiveChanged({required this.archivePath, super.cause, super.stackTrace});
  final String archivePath;
}

/// An entry could not be written into the workspace.
final class EntryWriteFailed extends AppException {
  const EntryWriteFailed({required this.entryPath, super.cause, super.stackTrace});
  final String entryPath;
}

/// A `.class` entry is not a readable class file (bad magic, truncated, malformed constant pool).
final class ClassFileCorrupt extends AppException {
  const ClassFileCorrupt({required this.entryPath, super.cause, super.stackTrace});
  final String entryPath;
}

/// No usable Java runtime was found.
final class JavaNotFound extends AppException {
  const JavaNotFound({super.cause, super.stackTrace});
}

/// A Java runtime was found but it is older than required.
final class JavaTooOld extends AppException {
  const JavaTooOld({required this.foundVersion, required this.requiredVersion, super.cause, super.stackTrace});
  final int foundVersion;
  final int requiredVersion;
}

/// The decompiler (and its fallback) failed for a class.
final class DecompilerFailed extends AppException {
  const DecompilerFailed({required this.className, super.cause, super.stackTrace});
  final String className;
}

/// The decompiler did not finish within the timeout.
final class DecompilerTimeout extends AppException {
  const DecompilerTimeout({required this.className, required this.timeout, super.cause, super.stackTrace});
  final String className;
  final Duration timeout;
}

/// The decompiler bridge could not be started (missing jar, JVM crashed on start, …).
final class DecompilerUnavailable extends AppException {
  const DecompilerUnavailable({super.cause, super.stackTrace});
}

/// The bytecode view needs `javap`, which only a JDK has (F5.2).
final class DisassemblerUnavailable extends AppException {
  const DisassemblerUnavailable({super.cause, super.stackTrace});
}

/// `javap` failed or timed out for a class.
final class DisassemblerFailed extends AppException {
  const DisassemblerFailed({required this.className, super.cause, super.stackTrace});
  final String className;
}

/// The workspace is opened by another instance.
final class WorkspaceLocked extends AppException {
  const WorkspaceLocked({required this.workspacePath, super.cause, super.stackTrace});
  final String workspacePath;
}

/// The workspace database was created by an incompatible app version.
final class WorkspaceSchemaMismatch extends AppException {
  const WorkspaceSchemaMismatch({
    required this.foundVersion,
    required this.expectedVersion,
    super.cause,
    super.stackTrace,
  });
  final int foundVersion;
  final int expectedVersion;
}

/// The directory to open does not contain a workspace of this app.
final class WorkspaceNotFound extends AppException {
  const WorkspaceNotFound({required this.workspacePath, super.cause, super.stackTrace});
  final String workspacePath;
}

/// The workspace database exists but cannot be read (corrupt or not a SQLite file).
final class WorkspaceCorrupt extends AppException {
  const WorkspaceCorrupt({required this.workspacePath, super.cause, super.stackTrace});
  final String workspacePath;
}

/// A new workspace must be created in an empty (or not yet existing) directory.
final class WorkspaceDirectoryNotEmpty extends AppException {
  const WorkspaceDirectoryNotEmpty({required this.workspacePath, super.cause, super.stackTrace});
  final String workspacePath;
}

/// The workspace lies inside an input, or an input lies inside the workspace (would scan itself).
final class WorkspaceOverlapsInput extends AppException {
  const WorkspaceOverlapsInput({required this.workspacePath, required this.inputPath, super.cause, super.stackTrace});
  final String workspacePath;
  final String inputPath;
}

/// An input file or directory does not exist.
final class InputNotFound extends AppException {
  const InputNotFound({required this.inputPath, super.cause, super.stackTrace});
  final String inputPath;
}

/// The disk is full.
final class StorageFull extends AppException {
  const StorageFull({super.cause, super.stackTrace});
}

/// The operating system denied access to a path.
final class PermissionDenied extends AppException {
  const PermissionDenied({required this.path, super.cause, super.stackTrace});
  final String path;
}

/// Anything that has no more specific mapping.
final class Unexpected extends AppException {
  const Unexpected({super.cause, super.stackTrace});
}
