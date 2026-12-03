import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/routes.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/java_tokenizer.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/member_links.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/type_links.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/usage_locator.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/common/errors/exception_mapper.dart';
import 'package:seclous_jdecompiler/core/decompilation/domain/decompiled_source_entity.dart';
import 'package:seclous_jdecompiler/core/decompilation/state/decompilation_provider.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/class_info_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/java_descriptors.dart';
import 'package:seclous_jdecompiler/core/inspection/state/inspection_provider.dart';
import 'package:seclous_jdecompiler/core/settings/state/settings_provider.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';
import 'package:seclous_jdecompiler/core/xref/state/xref_provider.dart';
import 'package:seclous_jdecompiler/presentation/archives/widgets/usages_view.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/pickers/path_picker.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/copy_button.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/highlighted_code_view.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';

/// *Source* sub-tab of the class view (F4.2): the decompiled source of the class (its top-level class for
/// nested classes), decompiled on first open and cached, shown highlighted with line numbers (F5.1). Type
/// names the xref index resolves to a scanned archive are links that open that class ([onOpenClass], F5.3); method
/// and field names (declared here or referenced) open their usages ([onOpenMemberUsages]), like the info panel.
/// Without a usable Java it offers to pick one. With [reveal], the first use of its target is scrolled into view
/// and its line flashes (a *Usages* row opened this class).
final class SourceView extends ConsumerWidget {
  final String sha256;
  final ArchiveEntryEntity entry;

  /// Opens a referenced class (type links); without it, type names are not clickable.
  final OpenClassCallback? onOpenClass;

  /// Shows the usages of a member (member links); without it, member names are not clickable.
  final ValueChanged<MemberReferenceEntity>? onOpenMemberUsages;

  /// Use to reveal once the source and its links are loaded.
  final SourceReveal? reveal;

  /// Called with the range of a link just before it is followed (navigation history: where the user was).
  final ValueChanged<CodeRange>? onFollowLink;

  /// Shows the declaration of a member declared in this source (a use of it was clicked); without it, the
  /// declaration is revealed right here, outside the navigation history.
  final ValueChanged<CodeRange>? onGoToDeclaration;

  const SourceView({
    required this.sha256,
    required this.entry,
    this.onOpenClass,
    this.onOpenMemberUsages,
    this.reveal,
    this.onFollowLink,
    this.onGoToDeclaration,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final key = (sha256: sha256, entry: entry);
    final state = ref.watch(decompiledSourceProvider(key));
    void retry() => ref.read(decompiledSourceProvider(key).notifier).retry();

    return switch (state) {
      AsyncData(:final value) when !state.isLoading => _Result(
        sha256: sha256,
        source: value,
        entry: entry,
        onRetry: retry,
        onOpenClass: onOpenClass,
        onOpenMemberUsages: onOpenMemberUsages,
        reveal: reveal,
        onFollowLink: onFollowLink,
        onGoToDeclaration: onGoToDeclaration,
      ),
      AsyncError(:final error) when !state.isLoading => _JavaOrError(error: error, onRetry: retry),
      _ => Center(
        key: const Key('source.loading'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: Spacing.m),
            Text(l10n.sourceDecompiling, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    };
  }
}

final class _Result extends ConsumerWidget {
  final String sha256;
  final DecompiledSourceEntity source;
  final ArchiveEntryEntity entry;
  final VoidCallback onRetry;
  final OpenClassCallback? onOpenClass;
  final ValueChanged<MemberReferenceEntity>? onOpenMemberUsages;
  final SourceReveal? reveal;
  final ValueChanged<CodeRange>? onFollowLink;
  final ValueChanged<CodeRange>? onGoToDeclaration;

  const _Result({
    required this.sha256,
    required this.source,
    required this.entry,
    required this.onRetry,
    required this.onOpenClass,
    required this.onOpenMemberUsages,
    required this.reveal,
    required this.onFollowLink,
    required this.onGoToDeclaration,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final mono = theme.extension<CodeTheme>()!.textStyle;
    final status = theme.extension<StatusTheme>()!;
    final nested = source.entryName != entry.name;
    final linkKey = (sha256: sha256, entryName: source.entryName);
    final typeTargets = onOpenClass == null && reveal == null ? null : ref.watch(sourceLinkTargetsProvider(linkKey));
    final memberTargets = onOpenMemberUsages == null && reveal == null
        ? null
        : ref.watch(sourceMemberTargetsProvider(linkKey));
    final classInfo = onOpenMemberUsages == null ? null : _topLevelInfo(ref);

    final text = source.source;
    if (text == null) {
      return ListView(
        key: const Key('source.failed'),
        padding: const EdgeInsets.all(Spacing.l),
        children: [
          Row(
            children: [
              Icon(Icons.error_outline, color: theme.colorScheme.error),
              const SizedBox(width: Spacing.s),
              Flexible(child: Text(l10n.sourceFailedTitle, style: theme.textTheme.titleSmall)),
            ],
          ),
          const SizedBox(height: Spacing.s),
          Text(l10n.sourceFailedMessage, style: theme.textTheme.bodySmall),
          if (source.error case final error?)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(l10n.sourceDetails),
              children: [SelectableText(error, style: mono.copyWith(fontSize: 12))],
            ),
          const SizedBox(height: Spacing.s),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: const Key('source.retry'),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(l10n.sourceRetry),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.m, Spacing.xs, Spacing.s, Spacing.xs),
          child: Row(
            children: [
              if (source.engine == DecompilerEngine.cfr) ...[
                Icon(Icons.warning_amber_outlined, size: 16, color: status.warning),
                const SizedBox(width: Spacing.xs),
              ],
              Flexible(
                child: AppTooltip(
                  message: source.engine == DecompilerEngine.cfr ? source.error ?? '' : '',
                  child: Text(
                    [
                      source.engine == DecompilerEngine.cfr ? l10n.sourceByCfr : l10n.sourceByVineflower,
                      if (nested)
                        l10n.sourceNestedNote(
                          JavaDescriptors.className(source.entryName.replaceAll(RegExp(r'\.class$'), '')),
                        ),
                    ].join(' · '),
                    key: const Key('source.engine'),
                    style: theme.textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const Spacer(),
              if (onOpenClass != null && ref.watch(archiveIndexedProvider(sha256)).value == false)
                AppTooltip(
                  message: l10n.sourceLinksNeedIndex,
                  child: Padding(
                    key: const Key('source.linksNeedIndex'),
                    padding: const EdgeInsets.symmetric(horizontal: Spacing.xs),
                    child: Icon(Icons.link_off, size: 16, color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
              CopyButton(value: text, tooltip: l10n.sourceCopy),
              PopupOwner(
                child: IconButton(
                  key: const Key('source.retry'),
                  tooltip: l10n.sourceRetry,
                  iconSize: 16,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.refresh),
                  onPressed: onRetry,
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: _SourceCode(
            text: text,
            sha256: sha256,
            topLevelClass: source.entryName.replaceAll(RegExp(r'\.class$'), ''),
            targets: typeTargets?.value ?? const [],
            classInfo: classInfo?.info,
            memberTargets: memberTargets?.value ?? const [],
            onOpenClass: onOpenClass,
            onOpenMemberUsages: onOpenMemberUsages,
            onFollowLink: onFollowLink,
            onGoToDeclaration: onGoToDeclaration,
            reveal: reveal,
            // Links are what the use is looked up in; without them only plain names are found. Declarations come
            // from the class file: without them a use could be placed on the declaration itself.
            revealReady:
                !(typeTargets?.isLoading ?? false) &&
                !(memberTargets?.isLoading ?? false) &&
                !(classInfo?.loading ?? false),
          ),
        ),
      ],
    );
  }

  /// Class file of the top-level class the source shows (its declared members link to their usages), and
  /// whether it is still being read.
  ({ClassInfoEntity? info, bool loading}) _topLevelInfo(WidgetRef ref) {
    final content = source.entryName == entry.name ? null : ref.watch(archiveContentProvider(sha256));
    final top = content == null ? entry : content.value?.entries.where((e) => e.name == source.entryName).firstOrNull;
    if (top == null) return (info: null, loading: content?.isLoading ?? false);
    final info = ref.watch(classInfoProvider((sha256: sha256, entry: top)));
    return (info: info.value, loading: info.isLoading);
  }
}

/// The highlighted source; tokens and links are computed once per source / link targets.
final class _SourceCode extends StatefulWidget {
  final String text;
  final String sha256;

  /// Internal name of the class the source shows.
  final String topLevelClass;
  final List<ClassDependencyEntity> targets;

  /// Declared members of the top-level class, `null` while unknown.
  final ClassInfoEntity? classInfo;

  /// Members of other classes the source references.
  final List<MemberReferenceEntity> memberTargets;
  final OpenClassCallback? onOpenClass;
  final ValueChanged<MemberReferenceEntity>? onOpenMemberUsages;
  final ValueChanged<CodeRange>? onFollowLink;
  final ValueChanged<CodeRange>? onGoToDeclaration;
  final SourceReveal? reveal;

  /// The link targets are loaded: [reveal] can be looked up.
  final bool revealReady;

  const _SourceCode({
    required this.text,
    required this.sha256,
    required this.topLevelClass,
    required this.targets,
    required this.classInfo,
    required this.memberTargets,
    required this.revealReady,
    this.onOpenClass,
    this.onOpenMemberUsages,
    this.onFollowLink,
    this.onGoToDeclaration,
    this.reveal,
  });

  @override
  State<_SourceCode> createState() => _SourceCodeState();
}

final class _SourceCodeState extends State<_SourceCode> {
  late JavaTokens _tokens = JavaTokenizer.tokenize(widget.text);
  List<TypeLink<ClassDependencyEntity>> _typeMatches = const [];
  List<MemberLink> _memberMatches = const [];
  late List<CodeLink> _links = _resolveLinks();

  /// The reveal looked up last, and where it points.
  SourceReveal? _revealFor;
  CodeReveal? _codeReveal;

  @override
  void initState() {
    super.initState();
    _locateReveal();
  }

  @override
  void didUpdateWidget(_SourceCode oldWidget) {
    super.didUpdateWidget(oldWidget);
    final textChanged = oldWidget.text != widget.text;
    if (textChanged) _tokens = JavaTokenizer.tokenize(widget.text);
    if (textChanged ||
        !identical(oldWidget.targets, widget.targets) ||
        !identical(oldWidget.classInfo, widget.classInfo) ||
        !identical(oldWidget.memberTargets, widget.memberTargets) ||
        oldWidget.topLevelClass != widget.topLevelClass) {
      _links = _resolveLinks();
    }
    _locateReveal();
  }

  /// Looks a new [_SourceCode.reveal] up once the links are known (once per reveal); a range needs no lookup.
  void _locateReveal() {
    final reveal = widget.reveal;
    if (reveal == null || identical(reveal, _revealFor)) return;
    if (reveal.range case final at?) {
      _revealFor = reveal;
      _codeReveal = CodeReveal(at.start, at.end);
      return;
    }
    if (!widget.revealReady) return;
    _revealFor = reveal;
    final range = UsageLocator.find(
      widget.text,
      _tokens,
      reveal.target!,
      memberLinks: _memberMatches,
      typeLinks: [for (final l in _typeMatches) (start: l.start, end: l.end, className: l.target.className)],
    );
    _codeReveal = range == null ? null : CodeReveal(range.start, range.end);
  }

  /// The top-level class's own (non-synthetic) fields and methods as link targets in this archive.
  List<MemberReferenceEntity> _declared() {
    final info = widget.classInfo;
    if (info == null) return const [];
    MemberReferenceEntity of(MemberEntity m, XrefMemberKind kind) => MemberReferenceEntity(
      ownerClass: info.internalName,
      kind: kind,
      name: m.name,
      descriptor: m.descriptor,
      archiveSha256: widget.sha256,
      archivePath: '', // the shown archive: opened as a tab, its path is not needed
      entryName: '${widget.topLevelClass}.class',
    );
    return [
      for (final f in info.fields)
        if (!f.isSynthetic) of(f, XrefMemberKind.field),
      for (final m in info.methods)
        if (!m.isSynthetic && !m.name.startsWith('<')) of(m, XrefMemberKind.method),
    ];
  }

  /// Resolves type and member names; only those with a callback become clickable.
  List<CodeLink> _resolveLinks() {
    _typeMatches = TypeLinks.resolve(
      widget.text,
      _tokens.identifiers,
      widget.targets,
      (target) => target.className,
      topLevelClass: widget.topLevelClass,
    );
    _memberMatches = MemberLinks.resolve(widget.text, _tokens, declared: _declared(), referenced: widget.memberTargets);
    final types = [
      if (widget.onOpenClass case final open?)
        for (final link in _typeMatches)
          CodeLink(link.start, link.end, (_) {
            final t = link.target;
            widget.onFollowLink?.call((start: link.start, end: link.end));
            open(t.archiveSha256!, t.archivePath!, t.entryName!);
          }),
    ];
    final members = [
      if (widget.onOpenMemberUsages != null)
        for (final link in _memberMatches)
          CodeLink(link.start, link.end, (position) => _openMember(link, position), member: true),
    ];
    return [...types, ...members]..sort((a, b) => a.start - b.start);
  }

  /// A use of a member declared in this source jumps to its declaration (scrolled into view, line flashed), like
  /// an IDE; the declaration itself and members of other classes open their usages. Several targets (overloads,
  /// the same name on other classes) offer a menu first.
  Future<void> _openMember(MemberLink link, Offset position) async {
    final open = widget.onOpenMemberUsages;
    if (open == null) return;
    final targets = link.targets;
    final picked = targets.length == 1 ? targets.single : await _pickMember(targets, position);
    if (picked == null || !mounted) return;
    widget.onFollowLink?.call((start: link.start, end: link.end));
    final declaration = link.declaration ? null : _declarationOf(picked);
    if (declaration == null) return open(picked);
    if (widget.onGoToDeclaration case final go?) return go(declaration);
    setState(() => _codeReveal = CodeReveal(declaration.start, declaration.end));
  }

  /// Where [member] is declared in this source (a declaration link naming only it, else any naming it).
  CodeRange? _declarationOf(MemberReferenceEntity member) {
    CodeRange? any;
    for (final l in _memberMatches) {
      if (!l.declaration || !l.targets.contains(member)) continue;
      if (l.targets.length == 1) return (start: l.start, end: l.end);
      any ??= (start: l.start, end: l.end);
    }
    return any;
  }

  Future<MemberReferenceEntity?> _pickMember(List<MemberReferenceEntity> targets, Offset position) {
    final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
    final local = overlay.globalToLocal(position);
    final mono = Theme.of(context).extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    return showMenu<MemberReferenceEntity>(
      context: context,
      position: RelativeRect.fromRect(local & const Size(1, 1), Offset.zero & overlay.size),
      items: [
        PopupMenuItem(enabled: false, height: 32, child: Text(context.l10n.sourceMemberMenuTitle)),
        for (final (index, t) in targets.indexed)
          PopupMenuItem(
            key: Key('source.memberMenu.$index'),
            value: t,
            child: Row(
              children: [
                Icon(t.isMethod ? Icons.functions : Icons.label_outline, size: 14),
                const SizedBox(width: Spacing.xs),
                Flexible(
                  child: Text(t.label, style: mono, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => HighlightedCodeView(
    text: widget.text,
    tokens: _tokens.tokens,
    links: _links,
    textKey: const Key('source.text'),
    scrollKey: const Key('source.scroll'),
    horizontalKey: const Key('source.hscroll'),
    reveal: _codeReveal,
  );
}

/// Asks the *Source* tab to show where the class uses [target] (a *Usages* row was opened), or the [range] given
/// (navigation history, a jump to a declaration). Compared by identity: each request reveals once.
final class SourceReveal {
  final XrefTarget? target;
  final CodeRange? range;

  SourceReveal(XrefTarget this.target) : range = null;

  SourceReveal.at(CodeRange this.range) : target = null;
}

/// Error of the source view. Missing or too old Java gets the Java-home prompt (F4.1): pick a folder
/// (saved in the settings) or open the settings.
final class _JavaOrError extends ConsumerWidget {
  final Object error;
  final VoidCallback onRetry;

  const _JavaOrError({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final exception = ExceptionMapper.map(error);
    final needsJava = exception is JavaNotFound || exception is JavaTooOld || exception is DecompilerUnavailable;
    if (!needsJava) return AppErrorView(error: exception, onRetry: onRetry);

    Future<void> chooseJava() async {
      final directory = await ref.read(pathPickerProvider).pickDirectory();
      if (directory != null) await ref.read(settingsProvider.notifier).changeJavaPath(directory);
    }

    return SingleChildScrollView(
      key: const Key('source.needsJava'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppErrorView(error: exception),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.l),
            child: Wrap(
              spacing: Spacing.s,
              runSpacing: Spacing.s,
              children: [
                FilledButton.icon(
                  key: const Key('source.chooseJava'),
                  onPressed: chooseJava,
                  icon: const Icon(Icons.folder_open_outlined, size: 18),
                  label: Text(l10n.sourceChooseJava),
                ),
                OutlinedButton(
                  key: const Key('source.openSettings'),
                  onPressed: () => Navigator.of(context).pushNamed(Routes.settings),
                  child: Text(l10n.sourceOpenSettings),
                ),
                TextButton(onPressed: onRetry, child: Text(l10n.commonRetry)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
