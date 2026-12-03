import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/class_info_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/class_outline.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/java_descriptors.dart';
import 'package:seclous_jdecompiler/core/inspection/state/inspection_provider.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';
import 'package:seclous_jdecompiler/core/xref/state/xref_provider.dart';
import 'package:seclous_jdecompiler/presentation/archives/archives_route.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/format/formatters.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/build_index_button.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';

/// Opens class [entryName] of archive [sha256] (whose display path is [path]).
typedef OpenClassCallback = void Function(String sha256, String path, String entryName);

/// A member of the class whose usages are shown (`null` = the class itself).
typedef UsageMember = ({MemberEntity member, bool isMethod});

/// *Usages* sub-tab of the class view (F6.2, `mockups/d3`): which classes use the class (or the selected
/// field / method), and which classes it uses with where they come from (archive, JDK, unresolved).
/// Rows open the class. Without an index it offers to build one.
final class UsagesView extends ConsumerWidget {
  final String sha256;
  final ArchiveEntryEntity entry;
  final UsageMember? member;
  final ValueChanged<UsageMember?> onSelectMember;
  final OpenClassCallback onOpenClass;

  const UsagesView({
    required this.sha256,
    required this.entry,
    required this.member,
    required this.onSelectMember,
    required this.onOpenClass,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final indexed = ref.watch(archiveIndexedProvider(sha256));
    final infoState = ref.watch(classInfoProvider((sha256: sha256, entry: entry)));
    final info = infoState.value;

    if (indexed.hasError) return AppErrorView(error: indexed.error!);
    if (infoState.hasError) return AppErrorView(error: infoState.error!);
    if (indexed.value == null || info == null) return const Center(child: CircularProgressIndicator());
    if (indexed.value == false) {
      return Center(
        key: const Key('usages.notIndexed'),
        child: Padding(
          padding: const EdgeInsets.all(Spacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.hub_outlined, size: 32, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(height: Spacing.m),
              Text(l10n.usagesNotIndexed, style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
              const SizedBox(height: Spacing.m),
              const BuildIndexButton(),
            ],
          ),
        ),
      );
    }

    final member = this.member;
    final target = member == null
        ? XrefTarget.ofClass(info.internalName)
        : XrefTarget.ofMember(
            info.internalName,
            kind: member.isMethod ? XrefMemberKind.method : XrefMemberKind.field,
            name: member.member.name,
            descriptor: member.member.descriptor,
          );

    final usedBy = _UsedByList(target: target, selfSha256: sha256, onOpenClass: onOpenClass);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.m, Spacing.s, Spacing.m, Spacing.s),
          child: Row(
            children: [
              Text(l10n.usagesOf, style: theme.textTheme.bodySmall),
              const SizedBox(width: Spacing.s),
              Flexible(
                child: _TargetPicker(info: info, member: member, onSelect: onSelectMember),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: member != null
              ? usedBy
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final uses = _UsesList(sha256: sha256, entryName: entry.name, onOpenClass: onOpenClass);
                    if (constraints.maxWidth < 640) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: usedBy),
                          const Divider(height: 1),
                          Expanded(child: uses),
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: usedBy),
                        const VerticalDivider(width: 1),
                        Expanded(child: uses),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// Class itself or one of its (non-synthetic) fields and methods.
final class _TargetPicker extends StatelessWidget {
  final ClassInfoEntity info;
  final UsageMember? member;
  final ValueChanged<UsageMember?> onSelect;

  const _TargetPicker({required this.info, required this.member, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final mono = Theme.of(context).extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    final options = <UsageMember?>[
      null,
      for (final f in info.fields)
        if (!f.isSynthetic) (member: f, isMethod: false),
      for (final m in info.methods)
        if (!m.isSynthetic) (member: m, isMethod: true),
    ];
    String label(UsageMember? option) => option == null
        ? '${context.l10n.usagesWholeClass} ${info.simpleName}'
        : ClassOutline.memberLabel(option.member, isMethod: option.isMethod, simpleClassName: info.simpleName);
    final selected = options.indexWhere(
      (o) => o?.member.name == member?.member.name && o?.member.descriptor == member?.member.descriptor,
    );

    return DropdownButton<int>(
      key: const Key('usages.target'),
      isExpanded: true,
      isDense: true,
      underline: const SizedBox.shrink(),
      value: selected < 0 ? 0 : selected,
      items: [
        for (final (index, option) in options.indexed)
          DropdownMenuItem(
            key: Key('usages.target.$index'),
            value: index,
            child: Row(
              children: [
                Icon(
                  option == null
                      ? Icons.data_object
                      : option.isMethod
                      ? Icons.functions
                      : Icons.label_outline,
                  size: 14,
                ),
                const SizedBox(width: Spacing.xs),
                Flexible(
                  child: Text(label(option), style: mono, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
      ],
      onChanged: (index) => onSelect(options[index ?? 0]),
    );
  }
}

final class _ListHeader extends StatelessWidget {
  final String text;

  const _ListHeader(this.text);

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.m, Spacing.s, Spacing.m, Spacing.xs),
      child: Text(text, style: style),
    );
  }
}

/// One class row: simple name, package (muted) and an optional trailing label.
final class _ClassRow extends StatelessWidget {
  final String className;
  final Widget? trailing;
  final String? tooltip;
  final VoidCallback? onTap;

  const _ClassRow({required this.className, super.key, this.trailing, this.tooltip, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    final dot = className.lastIndexOf('.');
    final simple = className.substring(dot + 1);
    final package = dot < 0 ? '' : className.substring(0, dot);
    final row = InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.m, vertical: 6),
        child: Row(
          children: [
            Icon(Icons.data_object, size: 14, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: Spacing.s),
            Flexible(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: simple,
                      style: mono.copyWith(color: onTap == null ? null : theme.colorScheme.primary),
                    ),
                    if (package.isNotEmpty)
                      TextSpan(
                        text: '  $package',
                        style: mono.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: Spacing.s), trailing!],
          ],
        ),
      ),
    );
    return tooltip == null ? row : AppTooltip(message: tooltip!, child: row);
  }
}

final class _UsedByList extends ConsumerWidget {
  final XrefTarget target;
  final String selfSha256;
  final OpenClassCallback onOpenClass;

  const _UsedByList({required this.target, required this.selfSha256, required this.onOpenClass});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final state = ref.watch(classUsagesProvider(target));
    final usages = state.value;
    if (usages == null) {
      return state.hasError
          ? AppErrorView(error: state.error!, onRetry: () => ref.invalidate(classUsagesProvider(target)))
          : const Center(child: CircularProgressIndicator());
    }
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Column(
      key: const Key('usages.usedBy'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ListHeader(l10n.usagesUsedBy(Formatters.count(usages.length, locale))),
        Expanded(
          child: usages.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(Spacing.m),
                  child: Text(l10n.usagesNoneUsedBy, style: theme.textTheme.bodySmall),
                )
              : ListView.builder(
                  itemCount: usages.length,
                  itemBuilder: (context, index) {
                    final u = usages[index];
                    return _ClassRow(
                      key: Key('usages.usedBy.$index'),
                      className: u.name,
                      tooltip: '${u.archivePath}!/${u.entryName}',
                      trailing: u.archiveSha256 == selfSha256
                          ? null
                          : Text(ArchivesRoute.nameOf(u.archivePath), style: theme.textTheme.bodySmall),
                      onTap: () => onOpenClass(u.archiveSha256, u.archivePath, u.entryName),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

final class _UsesList extends ConsumerWidget {
  final String sha256;
  final String entryName;
  final OpenClassCallback onOpenClass;

  const _UsesList({required this.sha256, required this.entryName, required this.onOpenClass});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = theme.extension<StatusTheme>()!;
    final key = (sha256: sha256, entryName: entryName);
    final state = ref.watch(classDependenciesProvider(key));
    final uses = state.value;
    if (uses == null) {
      return state.hasError
          ? AppErrorView(error: state.error!, onRetry: () => ref.invalidate(classDependenciesProvider(key)))
          : const Center(child: CircularProgressIndicator());
    }
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Column(
      key: const Key('usages.uses'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ListHeader(l10n.usagesUses(Formatters.count(uses.length, locale))),
        Expanded(
          child: uses.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(Spacing.m),
                  child: Text(l10n.usagesNoneUses, style: theme.textTheme.bodySmall),
                )
              : ListView.builder(
                  itemCount: uses.length,
                  itemBuilder: (context, index) {
                    final u = uses[index];
                    final small = theme.textTheme.bodySmall;
                    final (Widget? trailing, String? tooltip) = switch (u.resolution) {
                      ClassResolution.archive => (
                        u.archiveSha256 == sha256 ? null : Text(ArchivesRoute.nameOf(u.archivePath!), style: small),
                        '${u.archivePath}!/${u.entryName}',
                      ),
                      ClassResolution.platform => (Text(l10n.usagesPlatform, style: small), null),
                      ClassResolution.unresolved => (
                        Text(l10n.usagesUnresolved, style: small?.copyWith(color: status.warning)),
                        l10n.usagesUnresolvedHint,
                      ),
                    };
                    final archiveSha = u.archiveSha256;
                    return _ClassRow(
                      key: Key('usages.uses.$index'),
                      className: JavaDescriptors.className(u.className),
                      trailing: trailing,
                      tooltip: tooltip,
                      onTap: archiveSha == null ? null : () => onOpenClass(archiveSha, u.archivePath!, u.entryName!),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
