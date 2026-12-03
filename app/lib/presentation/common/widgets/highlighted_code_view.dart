import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/code_token.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/code_scroll_view.dart';

/// A clickable range `[start, end)` of the code (F5.3). [onTap] gets the global tap position (for a menu).
/// Type links are drawn in the type color; member links keep their color and get a dotted underline.
final class CodeLink {
  final int start;
  final int end;
  final void Function(Offset globalPosition) onTap;
  final bool member;

  const CodeLink(this.start, this.end, this.onTap, {this.member = false});
}

/// Asks a [HighlightedCodeView] to scroll the range `[start, end)` into view and flash its line. Compared by
/// identity: a new instance reveals again, rebuilding with the same one does nothing.
final class CodeReveal {
  final int start;
  final int end;

  CodeReveal(this.start, this.end);
}

/// Read-only code with syntax highlighting (F5.1), a line-number gutter and optional clickable ranges.
///
/// Never wraps: long lines scroll horizontally ([CodeScrollView]). The text is selectable (the gutter is
/// not); both use a forced strut so line numbers stay aligned even where a fallback font is taller.
/// Colors come from [CodeTheme].
final class HighlightedCodeView extends StatefulWidget {
  final String text;

  /// Sorted, non-overlapping.
  final List<CodeToken> tokens;

  /// Sorted, non-overlapping; drawn in the type color, underlined.
  final List<CodeLink> links;

  /// Key of the selectable text.
  final Key? textKey;

  /// Key of the vertical scroll view.
  final Key? scrollKey;

  /// Key of the horizontal scroll view.
  final Key? horizontalKey;

  /// Range to scroll to (about a third from the top); its line is highlighted and fades out
  /// ([revealDuration]). Key of the highlight: `codeView.reveal`.
  final CodeReveal? reveal;

  /// How long a revealed line stays highlighted: fully for the first half, then fading out.
  static const revealDuration = Duration(milliseconds: 1600);

  const HighlightedCodeView({
    required this.text,
    required this.tokens,
    this.links = const [],
    this.textKey,
    this.scrollKey,
    this.horizontalKey,
    this.reveal,
    super.key,
  });

  static final _lineBreak = RegExp(r'\r\n|\n|\r');

  static List<String> lines(String text) => text.split(_lineBreak);

  @override
  State<HighlightedCodeView> createState() => _HighlightedCodeViewState();
}

final class _HighlightedCodeViewState extends State<HighlightedCodeView> with SingleTickerProviderStateMixin {
  final _recognizers = <TapGestureRecognizer>[];
  TextSpan? _span;
  CodeTheme? _spanTheme;
  TextStyle? _mono;
  late List<String> _lines = HighlightedCodeView.lines(widget.text);

  final _paragraphKey = GlobalKey();
  ScrollController? _vertical;

  /// The last reveal handled (see [CodeReveal]).
  CodeReveal? _revealed;

  /// Vertical extent of the highlighted line in the text's coordinates; `null` = no highlight.
  ({double top, double height})? _highlight;
  late final _flash = AnimationController(vsync: this, duration: HighlightedCodeView.revealDuration)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) setState(() => _highlight = null);
    });
  late final Animation<double> _flashOpacity = TweenSequence([
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 1),
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0).chain(CurveTween(curve: Curves.easeOut)), weight: 1),
  ]).animate(_flash);

  @override
  void initState() {
    super.initState();
    _scheduleReveal();
  }

  @override
  void didUpdateWidget(HighlightedCodeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text || oldWidget.tokens != widget.tokens || oldWidget.links != widget.links) {
      _lines = HighlightedCodeView.lines(widget.text);
      _span = null;
    }
    _scheduleReveal();
  }

  @override
  void dispose() {
    _flash.dispose();
    _disposeRecognizers();
    super.dispose();
  }

  /// Reveals a new [HighlightedCodeView.reveal] once the text is laid out.
  void _scheduleReveal() {
    final reveal = widget.reveal;
    if (reveal == null || identical(reveal, _revealed)) return;
    _revealed = reveal;
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(reveal));
  }

  /// The text's paragraph below [object] (links wrap it in a mouse region, the selection area in more).
  static RenderParagraph? _paragraphOf(RenderObject? object) {
    if (object == null || object is RenderParagraph) return object as RenderParagraph?;
    RenderParagraph? found;
    object.visitChildren((child) => found ??= _paragraphOf(child));
    return found;
  }

  void _reveal(CodeReveal reveal) {
    if (!mounted || !identical(reveal, widget.reveal)) return;
    final paragraph = _paragraphOf(_paragraphKey.currentContext?.findRenderObject());
    if (paragraph == null || !paragraph.hasSize) return;
    final start = reveal.start.clamp(0, widget.text.length);
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: start, extentOffset: reveal.end.clamp(start, widget.text.length)),
      boxHeightStyle: ui.BoxHeightStyle.max,
    );
    if (boxes.isEmpty) return;
    final word = boxes.first.toRect();

    // Vertically about a third from the top, then horizontally only as far as needed to show the range.
    final vertical = _vertical;
    if (vertical != null && vertical.hasClients) {
      final position = vertical.position;
      final offset = RenderAbstractViewport.of(paragraph).getOffsetToReveal(paragraph, 1 / 3, rect: word).offset;
      vertical.jumpTo(offset.clamp(position.minScrollExtent, position.maxScrollExtent));
    }
    paragraph.showOnScreen(rect: word.inflate(Spacing.l));

    setState(() => _highlight = (top: word.top, height: word.height));
    _flash.forward(from: 0);
  }

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  Color? _colorOf(CodeTokenKind kind, CodeTheme theme) => switch (kind) {
    CodeTokenKind.keyword || CodeTokenKind.literal || CodeTokenKind.opcode => theme.keyword,
    CodeTokenKind.type => theme.typeName,
    CodeTokenKind.string => theme.string,
    CodeTokenKind.number || CodeTokenKind.label => theme.number,
    CodeTokenKind.comment => theme.comment,
    CodeTokenKind.annotation => theme.annotation,
  };

  /// Splits the text at every token and link boundary; each piece gets its token's color, link pieces the
  /// link style and a tap recognizer.
  TextSpan _build(CodeTheme theme) {
    _disposeRecognizers();
    final text = widget.text;
    final tokens = widget.tokens;
    final links = widget.links;
    final children = <InlineSpan>[];
    var t = 0;
    var l = 0;
    var i = 0;
    while (i < text.length) {
      while (t < tokens.length && tokens[t].end <= i) {
        t++;
      }
      while (l < links.length && links[l].end <= i) {
        l++;
      }
      final token = t < tokens.length && tokens[t].start <= i ? tokens[t] : null;
      final link = l < links.length && links[l].start <= i ? links[l] : null;

      var end = text.length;
      if (token != null) {
        end = token.end;
      } else if (t < tokens.length) {
        end = tokens[t].start;
      }
      if (link != null) {
        end = end < link.end ? end : link.end;
      } else if (l < links.length && links[l].start < end) {
        end = links[l].start;
      }
      if (end <= i) end = i + 1;

      final piece = text.substring(i, end);
      if (link != null) {
        final recognizer = TapGestureRecognizer()..onTapUp = (details) => link.onTap(details.globalPosition);
        _recognizers.add(recognizer);
        children.add(
          TextSpan(
            text: piece,
            recognizer: recognizer,
            mouseCursor: SystemMouseCursors.click,
            style: link.member
                ? TextStyle(
                    color: token == null ? null : _colorOf(token.kind, theme),
                    decoration: TextDecoration.underline,
                    decorationStyle: TextDecorationStyle.dotted,
                    decorationColor: theme.lineNumber,
                  )
                : TextStyle(
                    color: theme.typeName,
                    decoration: TextDecoration.underline,
                    decorationColor: theme.typeName.withValues(alpha: 0.5),
                  ),
          ),
        );
      } else if (token != null) {
        children.add(
          TextSpan(
            text: piece,
            style: TextStyle(color: _colorOf(token.kind, theme)),
          ),
        );
      } else {
        children.add(TextSpan(text: piece));
      }
      i = end;
    }
    return TextSpan(style: _mono, children: children);
  }

  @override
  Widget build(BuildContext context) {
    final codeTheme = Theme.of(context).extension<CodeTheme>()!;
    // Resolved against the default text style, exactly as the Text widgets below render it (an inherited
    // letter spacing would otherwise make lines wider than measured).
    final mono = DefaultTextStyle.of(context).style.merge(codeTheme.textStyle);
    if (_mono != mono) {
      _mono = mono;
      _span = null;
    }
    if (_span == null || _spanTheme != codeTheme) {
      _span = _build(codeTheme);
      _spanTheme = codeTheme;
    }
    final strut = StrutStyle.fromTextStyle(mono, forceStrutHeight: true);
    final gutter = [for (var n = 1; n <= _lines.length; n++) '$n'].join('\n');
    final gutterWidth = CodeScrollView.linesWidth(context, ['${_lines.length}'], mono);

    return CodeScrollView(
      horizontalKey: widget.horizontalKey,
      contentWidth: gutterWidth + Spacing.l + CodeScrollView.linesWidth(context, _lines, mono) + 2 * Spacing.l,
      builder: (context, vertical) {
        _vertical = vertical;
        final highlight = _highlight;
        return SelectionArea(
          child: SingleChildScrollView(
            key: widget.scrollKey,
            controller: vertical,
            padding: const EdgeInsets.symmetric(vertical: Spacing.l, horizontal: Spacing.m),
            child: Stack(
              children: [
                // Behind the line, across gutter and text.
                if (highlight != null)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: highlight.top,
                    height: highlight.height,
                    child: FadeTransition(
                      key: const Key('codeView.reveal'),
                      opacity: _flashOpacity,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: codeTheme.revealHighlight,
                          border: Border(
                            left: BorderSide(
                              color: codeTheme.revealHighlight.withValues(alpha: 1),
                              width: Styling.revealHighlightBarWidth,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectionContainer.disabled(
                      child: ExcludeSemantics(
                        child: SizedBox(
                          width: gutterWidth,
                          child: Text(
                            gutter,
                            textAlign: TextAlign.right,
                            strutStyle: strut,
                            style: mono.copyWith(color: codeTheme.lineNumber),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: Spacing.l),
                    KeyedSubtree(
                      key: _paragraphKey,
                      child: Text.rich(_span!, key: widget.textKey, strutStyle: strut, softWrap: false),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
