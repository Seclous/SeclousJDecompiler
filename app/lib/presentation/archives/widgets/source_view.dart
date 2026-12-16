import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/routes.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/java_tokenizer.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/member_links.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/source_links.dart';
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

  /// A [SourceReveal.declaration] was found at a range (the class view records it in the navigation history).
  final DeclarationRevealedCallback? onDeclarationRevealed;

  /// Shows another use of the revealed target (the step bar); without it, it is revealed right here.
  final StepUseCallback? onStepUse;

  /// Goes to a line (`Ctrl+G`) as a navigation; without it, the line is revealed right here.
  final GoToLineCallback? onGoToLine;

  const SourceView({
    required this.sha256,
    required this.entry,
    this.onOpenClass,
    this.onOpenMemberUsages,
    this.reveal,
    this.onFollowLink,
    this.onGoToDeclaration,
    this.onDeclarationRevealed,
    this.onStepUse,
    this.onGoToLine,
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
        onDeclarationRevealed: onDeclarationRevealed,
        onStepUse: onStepUse,
        onGoToLine: onGoToLine,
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

  /// A [SourceReveal.declaration] was found at a range (the class view records it in the navigation history).
  final DeclarationRevealedCallback? onDeclarationRevealed;
  final StepUseCallback? onStepUse;
  final GoToLineCallback? onGoToLine;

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
    required this.onDeclarationRevealed,
    required this.onStepUse,
    required this.onGoToLine,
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
            onDeclarationRevealed: onDeclarationRevealed,
            onStepUse: onStepUse,
            onGoToLine: onGoToLine,
            // A nested class's members are not declared in the top-level class's body the declarations are found in.
            reveal: nested && reveal?.declaration != null ? null : reveal,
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

  /// A [SourceReveal.declaration] was found at a range (the class view records it in the navigation history).
  final DeclarationRevealedCallback? onDeclarationRevealed;
  final StepUseCallback? onStepUse;
  final GoToLineCallback? onGoToLine;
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
    this.onDeclarationRevealed,
    this.onStepUse,
    this.onGoToLine,
    this.reveal,
  });

  @override
  State<_SourceCode> createState() => _SourceCodeState();
}

final class _SourceCodeState extends State<_SourceCode> {
  late JavaTokens _tokens = JavaTokenizer.tokenize(widget.text);
  late SourceLinks _source;
  late List<CodeLink> _links;

  /// The reveal handled last, and where it points.
  SourceReveal? _revealFor;
  CodeReveal? _codeReveal;

  /// Uses of the revealed target in this source (the step bar), looked up once the links are known; the reveal
  /// they belong to; where the view is among them; whether the user closed the bar.
  List<CodeRange>? _uses;
  SourceReveal? _usesFor;
  CodeRange? _at;
  var _usesClosed = false;

  @override
  void initState() {
    super.initState();
    _links = _resolveLinks();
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

  /// Handles a new [_SourceCode.reveal]: a range is shown at once; a target's uses are looked up once the links are
  /// known (the first one is shown unless a range was given).
  void _locateReveal() {
    final reveal = widget.reveal;
    if (reveal == null) return;
    if (!identical(reveal, _revealFor)) {
      _revealFor = reveal;
      _uses = null;
      _usesFor = null;
      _usesClosed = false;
      _at = reveal.range;
      if (reveal.range case final at?) _codeReveal = CodeReveal(at.start, at.end);
    }
    if (reveal.declaration case final member? when !identical(reveal, _usesFor) && widget.revealReady) {
      _usesFor = reveal;
      if (_source.declarationOf(member.name, member.descriptor) case final at?) {
        _codeReveal = CodeReveal(at.start, at.end);
        // Called from initState / didUpdateWidget: the parent reports to the history after this frame.
        if (widget.onDeclarationRevealed case final revealed?) {
          WidgetsBinding.instance.addPostFrameCallback((_) => revealed(reveal, at));
        }
      }
      return;
    }
    final target = reveal.target;
    if (target == null || identical(reveal, _usesFor) || !widget.revealReady) return;
    _usesFor = reveal;
    final uses = _source.usesOf(target);
    _uses = uses;
    if (reveal.range == null) {
      _at = uses.firstOrNull;
      _codeReveal = _at == null ? null : CodeReveal(_at!.start, _at!.end);
    }
  }

  /// Shows use [to] of the revealed target: a navigation through [_SourceCode.onStepUse], else right here.
  void _stepTo(CodeRange to) {
    final target = widget.reveal?.target;
    if (target == null) return;
    if (widget.onStepUse case final step?) return step(target, to);
    setState(() {
      _at = to;
      _codeReveal = CodeReveal(to.start, to.end);
    });
  }

  /// Resolves type and member names; only those with a callback become clickable.
  List<CodeLink> _resolveLinks() {
    _source = SourceLinks.resolve(
      text: widget.text,
      tokens: _tokens,
      sha256: widget.sha256,
      topLevelClass: widget.topLevelClass,
      typeTargets: widget.targets,
      classInfo: widget.classInfo,
      memberTargets: widget.memberTargets,
    );
    final types = [
      if (widget.onOpenClass case final open?)
        for (final link in _source.types)
          CodeLink(link.start, link.end, (_) {
            final t = link.target;
            widget.onFollowLink?.call((start: link.start, end: link.end));
            open(t.archiveSha256!, t.archivePath!, t.entryName!);
          }),
    ];
    final members = [
      if (widget.onOpenMemberUsages != null)
        for (final link in _source.members)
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
    for (final l in _source.members) {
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
  Widget build(BuildContext context) {
    final code = HighlightedCodeView(
      text: widget.text,
      tokens: _tokens.tokens,
      links: _links,
      textKey: const Key('source.text'),
      scrollKey: const Key('source.scroll'),
      horizontalKey: const Key('source.hscroll'),
      reveal: _codeReveal,
      find: widget.reveal?.find,
      onGoToLine: widget.onGoToLine,
    );
    final target = widget.reveal?.target;
    final uses = _uses;
    if (target == null || uses == null || _usesClosed) return code;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _UseStepper(
          target: target,
          uses: uses,
          at: _at,
          onStep: _stepTo,
          onClose: () => setState(() => _usesClosed = true),
        ),
        const Divider(height: 1),
        Expanded(child: code),
      ],
    );
  }
}

/// Bar above the source while it shows uses of a target (a *Usages* row or use was opened): "Use 2 of 5" and
/// previous / next (wrapping around). When the view is between uses (it followed a link and came back), previous
/// / next go to the nearest use before / after it.
final class _UseStepper extends StatelessWidget {
  final XrefTarget target;
  final List<CodeRange> uses;
  final CodeRange? at;
  final ValueChanged<CodeRange> onStep;
  final VoidCallback onClose;

  const _UseStepper({
    required this.target,
    required this.uses,
    required this.at,
    required this.onStep,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final name = target.memberName ?? JavaDescriptors.className(target.className).split('.').last;
    final position = at?.start ?? -1;
    final index = uses.indexWhere((u) => u.start == position);
    final before = uses.lastIndexWhere((u) => u.start < position);
    final after = uses.indexWhere((u) => u.start > position);
    final previous = index >= 0
        ? uses[(index - 1 + uses.length) % uses.length]
        : before >= 0
        ? uses[before]
        : uses.lastOrNull;
    final next = index >= 0 ? uses[(index + 1) % uses.length] : (after >= 0 ? uses[after] : uses.firstOrNull);
    final canStep = uses.length > 1 || (index < 0 && uses.isNotEmpty);

    Widget button(String key, String tooltip, IconData icon, CodeRange? to) => PopupOwner(
      child: IconButton(
        key: Key(key),
        tooltip: tooltip,
        iconSize: 18,
        visualDensity: VisualDensity.compact,
        icon: Icon(icon),
        onPressed: canStep && to != null ? () => onStep(to) : null,
      ),
    );

    return Container(
      key: const Key('source.uses'),
      color: theme.colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.fromLTRB(Spacing.m, 0, Spacing.xs, 0),
      child: Row(
        children: [
          Icon(Icons.manage_search, size: 16, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: Spacing.s),
          Expanded(
            child: Text(
              uses.isEmpty
                  ? l10n.sourceUsesNone(name)
                  : index >= 0
                  ? l10n.sourceUsesPosition(index + 1, uses.length, name)
                  : l10n.sourceUsesCount(uses.length, name),
              key: const Key('source.uses.label'),
              style: theme.textTheme.bodySmall,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          button('source.uses.previous', l10n.sourceUsesPrevious, Icons.keyboard_arrow_up, previous),
          button('source.uses.next', l10n.sourceUsesNext, Icons.keyboard_arrow_down, next),
          PopupOwner(
            child: IconButton(
              key: const Key('source.uses.close'),
              tooltip: l10n.sourceUsesClose,
              iconSize: 16,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close),
              onPressed: onClose,
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks the *Source* tab to show where the class uses [target] — the use at [range], or its first use — or just
/// [range] (navigation history, a jump to a declaration). With a target, a bar steps through all its uses.
/// Compared by identity: each request reveals once.
/// Shows use [at] of [target] in the shown source (the step bar of the *Source* tab).
typedef StepUseCallback = void Function(XrefTarget target, CodeRange at);

/// The member of a [SourceReveal.declaration] was found at [at] in the shown source.
typedef DeclarationRevealedCallback = void Function(SourceReveal reveal, CodeRange at);

final class SourceReveal {
  final XrefTarget? target;
  final CodeRange? range;

  /// The declaration of this member of the shown class (a search hit, F7.1; a member of the info panel).
  final ({String name, String descriptor})? declaration;

  /// Opens the find bar / goes to a line (a search hit, F7).
  final CodeFind? find;

  SourceReveal(XrefTarget this.target, {this.range}) : declaration = null, find = null;

  SourceReveal.at(CodeRange this.range, {this.target}) : declaration = null, find = null;

  SourceReveal.declaration(({String name, String descriptor}) this.declaration)
    : target = null,
      range = null,
      find = null;

  SourceReveal.find(CodeFind this.find) : target = null, range = null, declaration = null;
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
