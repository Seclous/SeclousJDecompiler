import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/overview_card.dart';

/// A running background job (UI guidelines §6 "Long job"): progress bar, status line (refreshed every
/// second for the elapsed time), current item and the cancel action. Keys: `<jobKey>`, `<jobKey>.cancel`.
final class JobCard extends StatefulWidget {
  final String jobKey;
  final String title;

  /// 0–1, or `null` for indeterminate progress.
  final double? fraction;

  /// Status line for the given elapsed time (ignored while cancelling).
  final String Function(BuildContext context, Duration elapsed) status;
  final String? currentPath;
  final DateTime startedAt;
  final bool cancelling;
  final VoidCallback onCancel;

  const JobCard({
    required this.jobKey,
    required this.title,
    required this.fraction,
    required this.status,
    required this.startedAt,
    required this.cancelling,
    required this.onCancel,
    this.currentPath,
    super.key,
  });

  @override
  State<JobCard> createState() => _JobCardState();
}

final class _JobCardState extends State<JobCard> {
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
    final theme = Theme.of(context);
    final elapsed = DateTime.now().difference(widget.startedAt);
    final status = widget.cancelling
        ? context.l10n.scanCancelling
        : widget.status(context, elapsed.isNegative ? Duration.zero : elapsed);

    return OverviewCard(
      key: Key(widget.jobKey),
      title: widget.title,
      trailing: OutlinedButton(
        key: Key('${widget.jobKey}.cancel'),
        onPressed: widget.cancelling ? null : widget.onCancel,
        child: Text(context.l10n.commonCancel),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(Styling.controlRadius),
            child: LinearProgressIndicator(value: widget.cancelling ? null : widget.fraction, minHeight: 6),
          ),
          const SizedBox(height: Spacing.s),
          Text(status, style: theme.textTheme.bodySmall),
          if (widget.currentPath case final path? when !widget.cancelling) ...[
            const SizedBox(height: Spacing.xs),
            AppTooltip(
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
