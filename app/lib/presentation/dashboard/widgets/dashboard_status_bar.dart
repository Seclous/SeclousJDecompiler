import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';

/// Status bar of the main window: workspace path and the offline indicator.
final class DashboardStatusBar extends StatelessWidget {
  /// Path of the open workspace, or `null` when none is open.
  final String? workspacePath;

  const DashboardStatusBar({required this.workspacePath, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final textStyle = theme.textTheme.bodySmall?.copyWith(fontSize: 11);

    return Container(
      height: Styling.statusBarHeight,
      padding: const EdgeInsets.symmetric(horizontal: Spacing.m),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: theme.colorScheme.outlineVariant)),
      ),
      child: Row(
        children: [
          Expanded(
            child: workspacePath == null
                ? Text(l10n.dashboardStatusNoWorkspace, style: textStyle)
                : Text(
                    workspacePath!,
                    style: theme.extension<CodeTheme>()!.textStyle.copyWith(
                      fontSize: 11,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
          ),
          Icon(Icons.cloud_off_outlined, size: 14, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: Spacing.xs),
          Text(l10n.dashboardStatusOffline, style: textStyle),
        ],
      ),
    );
  }
}
