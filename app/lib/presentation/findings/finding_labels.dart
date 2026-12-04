import 'package:seclous_jdecompiler/core/findings/domain/finding_item_entity.dart';
import 'package:seclous_jdecompiler/l10n/generated/app_localizations.dart';

extension FindingTypeLabel on FindingType {
  String label(AppLocalizations l10n) => switch (this) {
    FindingType.archiveCorrupt => l10n.findingTypeArchiveCorrupt,
    FindingType.unsupportedArchive => l10n.findingTypeUnsupportedArchive,
    FindingType.pathTraversal => l10n.findingTypePathTraversal,
    FindingType.nestingTooDeep => l10n.findingTypeNestingTooDeep,
    FindingType.permissionDenied => l10n.findingTypePermissionDenied,
    FindingType.inputNotFound => l10n.findingTypeInputNotFound,
    FindingType.checksumMismatch => l10n.findingTypeChecksumMismatch,
    FindingType.archiveChanged => l10n.findingTypeArchiveChanged,
    FindingType.writeFailed => l10n.findingTypeWriteFailed,
    FindingType.decompilerFailed => l10n.findingTypeDecompilerFailed,
    FindingType.decompilerTimeout => l10n.findingTypeDecompilerTimeout,
    FindingType.classFileCorrupt => l10n.findingTypeClassFileCorrupt,
    FindingType.unknown => l10n.findingTypeUnknown,
  };
}

extension FindingJobLabel on FindingJob {
  String label(AppLocalizations l10n) => switch (this) {
    FindingJob.scan => l10n.findingJobScan,
    FindingJob.extract => l10n.findingJobExtract,
    FindingJob.indexing => l10n.findingJobIndex,
    FindingJob.decompile => l10n.findingJobDecompile,
    FindingJob.unknown => l10n.findingJobUnknown,
  };
}
