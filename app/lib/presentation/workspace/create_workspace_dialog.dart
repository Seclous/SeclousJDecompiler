import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_paths.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/pickers/path_picker.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';

/// Shows the "New workspace" dialog (F10.1: choose a directory, a name and inputs).
///
/// Errors (non-empty directory, overlapping input, …) are shown inside the dialog, which stays open
/// so nothing has to be entered again. Returns `true` once the workspace was created and opened.
Future<bool> showCreateWorkspaceDialog(BuildContext context) async {
  final created = await showDialog<bool>(context: context, builder: (context) => const CreateWorkspaceDialog());
  return created ?? false;
}

final class CreateWorkspaceDialog extends ConsumerStatefulWidget {
  const CreateWorkspaceDialog({super.key});

  @override
  ConsumerState<CreateWorkspaceDialog> createState() => _CreateWorkspaceDialogState();
}

final class _CreateWorkspaceDialogState extends ConsumerState<CreateWorkspaceDialog> {
  final _nameController = TextEditingController();
  final _inputs = <String>[];
  String? _directory;
  Object? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  bool get _canCreate => !_busy && _directory != null && _nameController.text.trim().isNotEmpty;

  Future<void> _pickDirectory() async {
    final directory = await ref.read(pathPickerProvider).pickDirectory();
    if (directory == null || !mounted) return;
    setState(() {
      // Keep a name the user typed; otherwise follow the directory name.
      final previousDefault = _directory == null ? '' : WorkspacePaths.defaultName(_directory!);
      if (_nameController.text.trim().isEmpty || _nameController.text == previousDefault) {
        _nameController.text = WorkspacePaths.defaultName(directory);
      }
      _directory = directory;
      _error = null;
    });
  }

  Future<void> _addInputs(Future<List<String>> Function() pick) async {
    final picked = await pick();
    if (!mounted) return;
    setState(() => _inputs.addAll(picked.where((path) => !_inputs.contains(path))));
  }

  Future<void> _create() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    await ref
        .read(workspaceProvider.notifier)
        .create(directory: _directory!, name: _nameController.text, inputs: List.of(_inputs));
    if (!mounted) return;
    final result = ref.read(workspaceProvider);
    if (result.hasError) {
      setState(() {
        _busy = false;
        _error = result.error;
      });
    } else {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final picker = ref.read(pathPickerProvider);
    final codeStyle = theme.extension<CodeTheme>()!.textStyle;

    return AlertDialog(
      title: Text(l10n.createWorkspaceTitle),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.createWorkspaceDirectoryLabel, style: theme.textTheme.titleSmall),
              const SizedBox(height: Spacing.xs),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _directory ?? l10n.createWorkspaceDirectoryNone,
                      key: const Key('createWorkspace.directory'),
                      style: _directory == null ? theme.textTheme.bodySmall : codeStyle,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: Spacing.s),
                  OutlinedButton(
                    key: const Key('createWorkspace.browse'),
                    onPressed: _busy ? null : _pickDirectory,
                    child: Text(l10n.createWorkspaceBrowse),
                  ),
                ],
              ),
              const SizedBox(height: Spacing.xs),
              Text(l10n.createWorkspaceDirectoryHelp, style: theme.textTheme.bodySmall),
              const SizedBox(height: Spacing.l),
              TextField(
                key: const Key('createWorkspace.name'),
                controller: _nameController,
                enabled: !_busy,
                decoration: InputDecoration(labelText: l10n.createWorkspaceNameLabel),
              ),
              const SizedBox(height: Spacing.l),
              Text(l10n.workspaceInputsTitle, style: theme.textTheme.titleSmall),
              const SizedBox(height: Spacing.xs),
              Text(l10n.createWorkspaceInputsHelp, style: theme.textTheme.bodySmall),
              for (final input in _inputs)
                Row(
                  children: [
                    Expanded(
                      child: Text(input, style: codeStyle, overflow: TextOverflow.ellipsis),
                    ),
                    PopupOwner(
                      child: IconButton(
                        tooltip: l10n.createWorkspaceRemoveInput,
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: _busy ? null : () => setState(() => _inputs.remove(input)),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: Spacing.s),
              Wrap(
                spacing: Spacing.s,
                children: [
                  TextButton.icon(
                    key: const Key('createWorkspace.addFiles'),
                    onPressed: _busy ? null : () => _addInputs(picker.pickFiles),
                    icon: const Icon(Icons.insert_drive_file_outlined, size: 18),
                    label: Text(l10n.workspaceAddFiles),
                  ),
                  TextButton.icon(
                    key: const Key('createWorkspace.addFolder'),
                    onPressed: _busy ? null : () => _addInputs(() async => [?await picker.pickDirectory()]),
                    icon: const Icon(Icons.folder_outlined, size: 18),
                    label: Text(l10n.workspaceAddFolder),
                  ),
                ],
              ),
              if (_error != null) AppErrorView(error: _error!),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(false), child: Text(l10n.commonCancel)),
        FilledButton(
          key: const Key('createWorkspace.create'),
          onPressed: _canCreate ? _create : null,
          child: _busy
              ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(l10n.createWorkspaceCreate),
        ),
      ],
    );
  }
}
