import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_progress_entity.dart';
import 'package:seclous_jdecompiler/presentation/common/format/formatters.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/job_card.dart';

/// Running scan: progress (indeterminate while files are discovered), counts, elapsed time,
/// current file and the cancel action.
final class ScanJobCard extends StatelessWidget {
  final ScanProgressEntity? progress;
  final DateTime startedAt;
  final bool cancelling;
  final VoidCallback onCancel;

  const ScanJobCard({
    required this.progress,
    required this.startedAt,
    required this.cancelling,
    required this.onCancel,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final progress = this.progress;
    return JobCard(
      jobKey: 'scanJob',
      title: context.l10n.scanJobTitle,
      fraction: progress?.fraction,
      currentPath: progress?.currentPath,
      startedAt: startedAt,
      cancelling: cancelling,
      onCancel: onCancel,
      status: (context, elapsed) {
        final l10n = context.l10n;
        final locale = Localizations.localeOf(context).toLanguageTag();
        return switch (progress) {
          null => l10n.scanDiscovering('0'),
          ScanProgressEntity(discovering: true) => l10n.scanDiscovering(Formatters.count(progress.filesTotal, locale)),
          _ => l10n.scanProgress(
            Formatters.count(progress.filesDone, locale),
            Formatters.count(progress.filesTotal, locale),
            Formatters.count(progress.archivesFound, locale),
            Formatters.elapsed(elapsed),
          ),
        };
      },
    );
  }
}
