import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/core/bytecode/state/bytecode_provider.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/bytecode_tokenizer.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/code_token.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/presentation/archives/widgets/source_view.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/copy_button.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/highlighted_code_view.dart';

/// *Bytecode* sub-tab of the class view (F5.2): `javap -c -p` output of exactly this class file (nested
/// classes have their own), highlighted. Only offered when the configured Java is a JDK. With a [reveal] range,
/// that range is scrolled into view and its line flashes (go to line, navigation history).
final class BytecodeView extends ConsumerWidget {
  final String sha256;
  final ArchiveEntryEntity entry;

  /// Range of the output to reveal once it is loaded (only [SourceReveal.range] is used).
  final SourceReveal? reveal;

  /// Goes to a line (`Ctrl+G`) as a navigation; without it, the line is revealed right here.
  final GoToLineCallback? onGoToLine;

  const BytecodeView({required this.sha256, required this.entry, this.reveal, this.onGoToLine, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final key = (sha256: sha256, entry: entry);
    final state = ref.watch(bytecodeProvider(key));
    return switch (state) {
      AsyncData(:final value) when !state.isLoading => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Spacing.m, Spacing.xs, Spacing.s, Spacing.xs),
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    l10n.bytecodeByJavap,
                    style: Theme.of(context).textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Spacer(),
                CopyButton(value: value, tooltip: l10n.bytecodeCopy),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _BytecodeCode(text: value, reveal: reveal, onGoToLine: onGoToLine),
          ),
        ],
      ),
      AsyncError(:final error) when !state.isLoading => AppErrorView(
        error: error,
        onRetry: () => ref.invalidate(bytecodeProvider(key)),
      ),
      _ => Center(
        key: const Key('bytecode.loading'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: Spacing.m),
            Text(l10n.bytecodeRunning, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    };
  }
}

/// Tokenizes once per output; turns each new reveal into one [CodeReveal].
final class _BytecodeCode extends StatefulWidget {
  final String text;
  final SourceReveal? reveal;
  final GoToLineCallback? onGoToLine;

  const _BytecodeCode({required this.text, required this.reveal, required this.onGoToLine});

  @override
  State<_BytecodeCode> createState() => _BytecodeCodeState();
}

final class _BytecodeCodeState extends State<_BytecodeCode> {
  late List<CodeToken> _tokens = BytecodeTokenizer.tokenize(widget.text);
  SourceReveal? _revealFor;
  CodeReveal? _codeReveal;

  @override
  void didUpdateWidget(_BytecodeCode oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) _tokens = BytecodeTokenizer.tokenize(widget.text);
  }

  CodeReveal? get _currentReveal {
    final reveal = widget.reveal;
    if (!identical(reveal, _revealFor)) {
      _revealFor = reveal;
      final range = reveal?.range;
      _codeReveal = range == null ? null : CodeReveal(range.start, range.end);
    }
    return _codeReveal;
  }

  @override
  Widget build(BuildContext context) => HighlightedCodeView(
    text: widget.text,
    tokens: _tokens,
    textKey: const Key('bytecode.text'),
    scrollKey: const Key('bytecode.scroll'),
    horizontalKey: const Key('bytecode.hscroll'),
    reveal: _currentReveal,
    onGoToLine: widget.onGoToLine,
  );
}
