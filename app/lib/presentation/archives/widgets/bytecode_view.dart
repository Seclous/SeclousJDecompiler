import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/core/bytecode/state/bytecode_provider.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/bytecode_tokenizer.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/code_token.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/archive_content_entity.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/copy_button.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/highlighted_code_view.dart';

/// *Bytecode* sub-tab of the class view (F5.2): `javap -c -p` output of exactly this class file (nested
/// classes have their own), highlighted. Only offered when the configured Java is a JDK.
final class BytecodeView extends ConsumerWidget {
  final String sha256;
  final ArchiveEntryEntity entry;

  const BytecodeView({required this.sha256, required this.entry, super.key});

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
          Expanded(child: _BytecodeCode(text: value)),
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

/// Tokenizes once per output.
final class _BytecodeCode extends StatefulWidget {
  final String text;

  const _BytecodeCode({required this.text});

  @override
  State<_BytecodeCode> createState() => _BytecodeCodeState();
}

final class _BytecodeCodeState extends State<_BytecodeCode> {
  late List<CodeToken> _tokens = BytecodeTokenizer.tokenize(widget.text);

  @override
  void didUpdateWidget(_BytecodeCode oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) _tokens = BytecodeTokenizer.tokenize(widget.text);
  }

  @override
  Widget build(BuildContext context) => HighlightedCodeView(
    text: widget.text,
    tokens: _tokens,
    textKey: const Key('bytecode.text'),
    scrollKey: const Key('bytecode.scroll'),
    horizontalKey: const Key('bytecode.hscroll'),
  );
}
