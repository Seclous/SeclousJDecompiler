import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_entity.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';

/// Overview tab of an open workspace: header with the "Add inputs" action and the list of inputs.
///
/// Stat cards, charts and jobs (UI guidelines §9) join once scan/extraction exist.
final class WorkspaceOverview extends StatelessWidget {
  final WorkspaceEntity workspace;
  final VoidCallback onAddFiles;
  final VoidCallback onAddFolder;

  const WorkspaceOverview({required this.workspace, required this.onAddFiles, required this.onAddFolder, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final createdAt = DateFormat.yMd(locale).add_Hm().format(workspace.createdAt.toLocal());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(l10n.dashboardTabOverview, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(width: Spacing.m),
            Expanded(
              child: Text(
                l10n.workspaceSummary(workspace.inputs.length, createdAt),
                style: theme.textTheme.bodySmall,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            MenuAnchor(
              menuChildren: [
                MenuItemButton(
                  leadingIcon: const Icon(Icons.insert_drive_file_outlined, size: 18),
                  onPressed: onAddFiles,
                  child: Text(l10n.workspaceAddFiles),
                ),
                MenuItemButton(
                  leadingIcon: const Icon(Icons.folder_outlined, size: 18),
                  onPressed: onAddFolder,
                  child: Text(l10n.workspaceAddFolder),
                ),
              ],
              builder: (context, controller, child) => OutlinedButton.icon(
                key: const Key('workspace.addInputs'),
                onPressed: () => controller.isOpen ? controller.close() : controller.open(),
                icon: const Icon(Icons.add, size: 18),
                label: Text(l10n.workspaceAddInputs),
              ),
            ),
          ],
        ),
        const SizedBox(height: Spacing.l),
        Expanded(
          child: Card(
            margin: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(Spacing.l, Spacing.m, Spacing.l, Spacing.s),
                  child: Text(l10n.workspaceInputsTitle, style: theme.textTheme.titleSmall),
                ),
                const Divider(height: 1),
                Expanded(
                  child: workspace.inputs.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(Spacing.l),
                            child: Text(
                              l10n.workspaceInputsEmpty,
                              style: theme.textTheme.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : ListView.builder(
                          itemCount: workspace.inputs.length,
                          itemBuilder: (context, index) => _InputTile(input: workspace.inputs[index]),
                        ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Spacing.m),
        Text(l10n.dashboardNotScannedMessage, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

final class _InputTile extends StatelessWidget {
  final WorkspaceInputEntity input;

  const _InputTile({required this.input});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDirectory = input.kind == InputKind.directory;

    return ListTile(
      dense: true,
      leading: Icon(isDirectory ? Icons.folder_outlined : Icons.insert_drive_file_outlined, size: 18),
      title: SelectableText(input.path, style: theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12)),
      trailing: Text(
        isDirectory ? l10n.workspaceInputKindDirectory : l10n.workspaceInputKindFile,
        style: theme.textTheme.bodySmall,
      ),
    );
  }
}
