import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/recent_workspace_entity.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';

/// Primary actions of the "no workspace" empty state (UI guidelines §6) plus the recent workspaces.
final class NoWorkspaceActions extends StatelessWidget {
  final VoidCallback onNew;
  final VoidCallback onOpen;
  final List<RecentWorkspaceEntity> recent;
  final ValueChanged<String> onOpenRecent;
  final ValueChanged<String> onForgetRecent;

  const NoWorkspaceActions({
    required this.onNew,
    required this.onOpen,
    required this.recent,
    required this.onOpenRecent,
    required this.onForgetRecent,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: Spacing.s,
          runSpacing: Spacing.s,
          alignment: WrapAlignment.center,
          children: [
            FilledButton.icon(
              key: const Key('workspace.new'),
              onPressed: onNew,
              icon: const Icon(Icons.create_new_folder_outlined, size: 18),
              label: Text(l10n.workspaceNew),
            ),
            OutlinedButton.icon(
              key: const Key('workspace.open'),
              onPressed: onOpen,
              icon: const Icon(Icons.folder_open_outlined, size: 18),
              label: Text(l10n.workspaceOpen),
            ),
          ],
        ),
        if (recent.isNotEmpty) ...[
          const SizedBox(height: Spacing.xl),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(Spacing.l, Spacing.m, Spacing.l, Spacing.xs),
                    child: Text(l10n.workspaceRecentTitle, style: theme.textTheme.titleSmall),
                  ),
                  for (final workspace in recent)
                    ListTile(
                      key: Key('workspace.recent.${workspace.path}'),
                      dense: true,
                      leading: const Icon(Icons.history, size: 18),
                      title: Text(workspace.name, overflow: TextOverflow.ellipsis),
                      subtitle: Text(
                        workspace.path,
                        overflow: TextOverflow.ellipsis,
                        style: theme.extension<CodeTheme>()!.textStyle.copyWith(
                          fontSize: 11,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      onTap: () => onOpenRecent(workspace.path),
                      trailing: PopupOwner(
                        child: IconButton(
                          tooltip: l10n.workspaceRecentForget,
                          icon: const Icon(Icons.close, size: 16),
                          onPressed: () => onForgetRecent(workspace.path),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
