import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/scan/domain/scan_progress_entity.dart';
import 'package:seclous_jdecompiler/presentation/common/format/formatters.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/overview_card.dart';

/// Running scan: progress (indeterminate while files are discovered), counts, elapsed time,
/// current file and the cancel action (UI guidelines §6 "Long job").
final class ScanJobCard extends StatefulWidget {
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
  State<ScanJobCard> createState() => _ScanJobCardState();
}

final class _ScanJobCardState extends State<ScanJobCard> {
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    // Keeps the elapsed time current between progress events.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final progress = widget.progress;
    final elapsed = DateTime.now().difference(widget.startedAt);

    final status = switch (progress) {
      _ when widget.cancelling => l10n.scanCancelling,
      null => l10n.scanDiscovering('0'),
      ScanProgressEntity(discovering: true) => l10n.scanDiscovering(Formatters.count(progress.filesTotal, locale)),
      _ => l10n.scanProgress(
        Formatters.count(progress.filesDone, locale),
        Formatters.count(progress.filesTotal, locale),
        Formatters.count(progress.archivesFound, locale),
        Formatters.elapsed(elapsed.isNegative ? Duration.zero : elapsed),
      ),
    };

    return OverviewCard(
      key: const Key('scanJob'),
      title: l10n.scanJobTitle,
      trailing: OutlinedButton(
        key: const Key('scanJob.cancel'),
        onPressed: widget.cancelling ? null : widget.onCancel,
        child: Text(l10n.commonCancel),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(Styling.controlRadius),
            child: LinearProgressIndicator(value: widget.cancelling ? null : progress?.fraction, minHeight: 6),
          ),
          const SizedBox(height: Spacing.s),
          Text(status, style: theme.textTheme.bodySmall),
          if (progress?.currentPath case final path? when !widget.cancelling) ...[
            const SizedBox(height: Spacing.xs),
            Tooltip(
              message: path,
              child: Text(
                path,
                style: theme.extension<CodeTheme>()!.textStyle.copyWith(
                  fontSize: 11,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
