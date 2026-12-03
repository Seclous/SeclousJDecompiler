/// Kind of a per-item problem found by a job (stored as its name in `findings.kind`).
///
/// Shared by all jobs because the findings table is; `findings.source` tells which job found it.
enum FindingKindIn {
  /// Corrupt, truncated or unreadable archive or entry.
  archiveCorrupt,

  /// Encrypted entries or unsupported compression methods.
  unsupportedArchive,

  /// Zip-slip entry name (`..`, absolute path, drive letter).
  pathTraversal,

  /// Nested deeper than the limit; not scanned.
  nestingTooDeep,

  /// An input or a file below an input could not be read.
  permissionDenied,

  /// An input no longer exists.
  inputNotFound,

  /// Extraction: the CRC32 or size of the written bytes differs from the central directory.
  checksumMismatch,

  /// Extraction: the archive file no longer has the SHA-256 it had during the scan.
  archiveChanged,

  /// Extraction: an entry could not be written to the workspace.
  writeFailed,

  /// Decompilation: Vineflower and the CFR fallback both failed on a class.
  decompilerFailed,

  /// Decompilation: Vineflower and the CFR fallback both timed out on a class.
  decompilerTimeout,

  /// Index: a class file could not be parsed.
  classFileCorrupt,
}
