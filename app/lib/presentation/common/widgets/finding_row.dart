import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/scan/domain/finding_entity.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_exception_message.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';

/// A finding: severity (icon + label) and localized message; path and details in the tooltip, or
/// below the message when [showPath] is set.
final class FindingRow extends StatelessWidget {
  final FindingEntity finding;
  final bool showPath;

  const FindingRow({required this.finding, this.showPath = false, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = theme.extension<StatusTheme>()!;
    final isError = finding.severity == FindingSeverity.error;
    final detail = finding.detail;
    final small = theme.extension<CodeTheme>()!.textStyle.copyWith(
      fontSize: 11,
      color: theme.colorScheme.onSurfaceVariant,
    );

    return AppTooltip(
      message: detail == null ? finding.path : '${finding.path}\n$detail',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.l, vertical: Spacing.s),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.warning_amber_outlined,
              size: 16,
              color: isError ? status.danger : status.warning,
            ),
            const SizedBox(width: Spacing.xs),
            SizedBox(
              width: 72,
              child: Text(
                isError ? l10n.findingSeverityError : l10n.findingSeverityWarning,
                style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appExceptionMessage(finding.problem, l10n),
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (showPath && detail != null) ...[
                    const SizedBox(height: 2),
                    Text(detail, style: small, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
