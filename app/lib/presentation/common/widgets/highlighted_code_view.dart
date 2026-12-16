import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/code_token.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/java_tokenizer.dart';
import 'package:seclous_jdecompiler/core/search/domain/text_matcher.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/code_scroll_view.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';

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

/// Asks a [HighlightedCodeView] to open its find bar with [query] and go to the first match on or after [line]
/// (1-based; the first match without it), or — without a query — to show [line]. Compared by identity like
/// [CodeReveal]. Search results open files with it (F7).
final class CodeFind {
  final TextQuery? query;
  final int? line;

  CodeFind({this.query, this.line});
}

/// Goes to line [to] of a [HighlightedCodeView]; [from] is the line the view was at (about a third from the top of
/// the viewport, `null` if unknown), so a navigation history can return to it.
typedef GoToLineCallback = void Function(CodeRange? from, CodeRange to);

/// Read-only code with syntax highlighting (F5.1), a line-number gutter, optional clickable ranges, a find bar
/// (F7.4: `Ctrl+F`, `F3` / `Shift+F3`, `Enter` / `Shift+Enter` in the field, `Esc` closes) and a go-to-line bar
/// (`Ctrl+G`, `Enter` jumps, `Esc` closes).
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

  /// Opens the find bar with a query / goes to a line (see [CodeFind]).
  final CodeFind? find;

  /// `false` highlights the matches of [find] without showing the bar (a preview).
  final bool showFindBar;

  /// Called instead of revealing the line right here when the go-to-line bar jumps (the caller reveals it through
  /// [reveal], e.g. as a navigation-history entry).
  final GoToLineCallback? onGoToLine;

  /// How long a revealed line stays highlighted: fully for the first half, then fading out.
  static const revealDuration = Duration(milliseconds: 1600);

  /// Matches highlighted by the find bar at most.
  static const maxFindMatches = 10000;

  const HighlightedCodeView({
    required this.text,
    required this.tokens,
    this.links = const [],
    this.textKey,
    this.scrollKey,
    this.horizontalKey,
    this.reveal,
    this.find,
    this.showFindBar = true,
    this.onGoToLine,
    super.key,
  });

  static final _lineBreak = RegExp(r'\r\n|\n|\r');

  static List<String> lines(String text) => text.split(_lineBreak);

  /// Offset of the start of 1-based [line] in [text] (clamped to the text).
  static int lineStart(String text, int line) {
    var offset = 0;
    for (var n = 1; n < line; n++) {
      final next = text.indexOf('\n', offset);
      if (next < 0) return offset;
      offset = next + 1;
    }
    return offset;
  }

  /// Range of 1-based [line] in [text] without its line break (clamped to the text).
  static CodeRange lineRange(String text, int line) => lineRangeAt(text, lineStart(text, line));

  /// Range of the line containing [offset] (clamped to the text), without its line break.
  static CodeRange lineRangeAt(String text, int offset) {
    final at = offset.clamp(0, text.length);
    final start = at == 0 ? 0 : text.lastIndexOf('\n', at - 1) + 1;
    var end = text.indexOf('\n', at);
    if (end < 0) end = text.length;
    if (end > start && text.codeUnitAt(end - 1) == 0x0D) end--;
    return (start: start, end: end);
  }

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
  final _stackKey = GlobalKey();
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

  // ----- find bar -----
  var _findOpen = false;
  final _findText = TextEditingController();
  final _findFocus = FocusNode(debugLabel: 'codeView.find');

  /// Focus of the code: a click takes it, so the find shortcuts (Ctrl+F, F3) reach this view.
  final _codeFocus = FocusNode(debugLabel: 'codeView');
  var _query = const TextQuery('');
  List<(int, int)> _matches = const [];
  var _current = -1;
  String? _findError;
  CodeFind? _findHandled;

  /// Boxes of the current match in the stack's coordinates (outlined).
  List<Rect> _currentBoxes = const [];

  // ----- go to line -----
  var _goToLineOpen = false;
  final _lineText = TextEditingController();
  final _lineFocus = FocusNode(debugLabel: 'codeView.goToLine');
  var _lineInvalid = false;

  @override
  void initState() {
    super.initState();
    _handleFind();
    _scheduleReveal();
  }

  @override
  void didUpdateWidget(HighlightedCodeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text || oldWidget.tokens != widget.tokens || oldWidget.links != widget.links) {
      _lines = HighlightedCodeView.lines(widget.text);
      _span = null;
      if (oldWidget.text != widget.text) _updateMatches(keepPosition: false);
    }
    _handleFind();
    _scheduleReveal();
  }

  @override
  void dispose() {
    _flash.dispose();
    _findText.dispose();
    _findFocus.dispose();
    _lineText.dispose();
    _lineFocus.dispose();
    _codeFocus.dispose();
    _disposeRecognizers();
    super.dispose();
  }

  /// Reveals a new [HighlightedCodeView.reveal] once the text is laid out.
  void _scheduleReveal() {
    final reveal = widget.reveal;
    if (reveal == null || identical(reveal, _revealed)) return;
    _revealed = reveal;
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(reveal.start, reveal.end, reveal));
  }

  /// Handles a new [HighlightedCodeView.find]: opens the bar with its query, or shows its line.
  void _handleFind() {
    final find = widget.find;
    if (find == null || identical(find, _findHandled)) return;
    _findHandled = find;
    final line = find.line;
    final query = find.query;
    if (query == null) {
      if (line == null) return;
      final range = HighlightedCodeView.lineRange(widget.text, line);
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(range.start, range.end, null));
      return;
    }
    _findOpen = true;
    _query = query;
    _findText.text = query.text;
    _span = null;
    _updateMatches(keepPosition: false);
    if (_matches.isEmpty) return;
    final from = line == null ? 0 : HighlightedCodeView.lineStart(widget.text, line);
    final index = _matches.indexWhere((m) => m.$1 >= from);
    _current = index < 0 ? 0 : index;
    WidgetsBinding.instance.addPostFrameCallback((_) => _goTo(_current));
  }

  /// The text's paragraph below [object] (links wrap it in a mouse region, the selection area in more).
  static RenderParagraph? _paragraphOf(RenderObject? object) {
    if (object == null || object is RenderParagraph) return object as RenderParagraph?;
    RenderParagraph? found;
    object.visitChildren((child) => found ??= _paragraphOf(child));
    return found;
  }

  /// Boxes of `[start, end)` in the paragraph's coordinates.
  List<TextBox> _boxes(RenderParagraph paragraph, int start, int end) {
    final s = start.clamp(0, widget.text.length);
    return paragraph.getBoxesForSelection(
      TextSelection(baseOffset: s, extentOffset: end.clamp(s, widget.text.length)),
      boxHeightStyle: ui.BoxHeightStyle.max,
    );
  }

  /// Scrolls `[start, end)` into view (vertically about a third from the top, horizontally only as far as needed) and
  /// flashes its line. With a [reveal], only while it is still the widget's.
  void _reveal(int start, int end, CodeReveal? reveal) {
    if (!mounted || (reveal != null && !identical(reveal, widget.reveal))) return;
    final paragraph = _paragraphOf(_paragraphKey.currentContext?.findRenderObject());
    if (paragraph == null || !paragraph.hasSize) return;
    final boxes = _boxes(paragraph, start, end);
    if (boxes.isEmpty) return;
    final word = boxes.first.toRect();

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

  // ----- go to line -----

  void _openGoToLine() {
    setState(() {
      _goToLineOpen = true;
      _lineInvalid = false;
    });
    _lineFocus.requestFocus();
    _lineText.selection = TextSelection(baseOffset: 0, extentOffset: _lineText.text.length);
  }

  void _closeGoToLine() {
    if (!_goToLineOpen) return;
    setState(() => _goToLineOpen = false);
    _codeFocus.requestFocus();
  }

  /// Jumps to the entered line (clamped to the text): through [HighlightedCodeView.onGoToLine], else right here.
  void _submitGoToLine() {
    final line = int.tryParse(_lineText.text.trim());
    if (line == null) {
      setState(() => _lineInvalid = true);
      return;
    }
    final to = HighlightedCodeView.lineRange(widget.text, line.clamp(1, _lines.length));
    final from = _visibleLine();
    _closeGoToLine();
    if (widget.onGoToLine case final go?) return go(from, to);
    _reveal(to.start, to.end, null);
  }

  /// The line about a third from the top of the viewport (where [_reveal] puts a line), `null` before layout.
  CodeRange? _visibleLine() {
    final paragraph = _paragraphOf(_paragraphKey.currentContext?.findRenderObject());
    if (paragraph == null || !paragraph.hasSize || !paragraph.attached) return null;
    if (RenderAbstractViewport.maybeOf(paragraph) case final RenderBox viewport when viewport.hasSize) {
      final point = paragraph.globalToLocal(viewport.localToGlobal(Offset(0, viewport.size.height / 3)));
      final offset = paragraph.getPositionForOffset(Offset(0, point.dy)).offset;
      return HighlightedCodeView.lineRangeAt(widget.text, offset);
    }
    return null;
  }

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  // ----- find -----

  void _openFind() {
    final wasOpen = _findOpen;
    setState(() => _findOpen = true);
    if (!wasOpen) _updateMatches(keepPosition: false);
    _findFocus.requestFocus();
    _findText.selection = TextSelection(baseOffset: 0, extentOffset: _findText.text.length);
  }

  void _closeFind() {
    if (!_findOpen) return;
    setState(() {
      _findOpen = false;
      _matches = const [];
      _current = -1;
      _currentBoxes = const [];
      _span = null;
    });
  }

  /// Recomputes the matches of the find bar's query; the current match stays the one at or after the old position.
  void _updateMatches({bool keepPosition = true}) {
    final previous = _current >= 0 && _current < _matches.length ? _matches[_current].$1 : 0;
    var matches = const <(int, int)>[];
    String? error;
    if (_findOpen && _query.text.isNotEmpty) {
      try {
        matches = TextMatcher.compile(_query).matchRanges(widget.text);
        if (matches.length > HighlightedCodeView.maxFindMatches) {
          matches = matches.sublist(0, HighlightedCodeView.maxFindMatches);
        }
      } on FormatException catch (e) {
        error = e.message;
      }
    }
    _matches = matches;
    _findError = error;
    _span = null;
    _currentBoxes = const [];
    if (matches.isEmpty) {
      _current = -1;
    } else {
      final index = keepPosition ? matches.indexWhere((m) => m.$1 >= previous) : 0;
      _current = index < 0 ? 0 : index;
    }
  }

  void _onQueryChanged(TextQuery query) {
    setState(() {
      _query = query;
      _updateMatches();
    });
    if (_current >= 0) WidgetsBinding.instance.addPostFrameCallback((_) => _goTo(_current));
  }

  void _step(int delta) {
    if (_matches.isEmpty) return;
    if (!_findOpen) setState(() => _findOpen = true);
    _goTo((_current + delta + _matches.length) % _matches.length);
  }

  /// Makes match [index] current: scrolled into view, its line flashed, outlined.
  void _goTo(int index) {
    if (!mounted || index < 0 || index >= _matches.length) return;
    final (start, end) = _matches[index];
    setState(() {
      _current = index;
      _span = null;
    });
    _reveal(start, end, null);
    final paragraph = _paragraphOf(_paragraphKey.currentContext?.findRenderObject());
    final stack = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (paragraph == null || stack == null || !paragraph.hasSize) return;
    final transform = paragraph.getTransformTo(stack);
    setState(
      () => _currentBoxes = [
        for (final b in _boxes(paragraph, start, end)) MatrixUtils.transformRect(transform, b.toRect()),
      ],
    );
  }

  // ----- painting -----

  Color? _colorOf(CodeTokenKind kind, CodeTheme theme) => switch (kind) {
    CodeTokenKind.keyword || CodeTokenKind.literal || CodeTokenKind.opcode => theme.keyword,
    CodeTokenKind.type => theme.typeName,
    CodeTokenKind.string => theme.string,
    CodeTokenKind.number || CodeTokenKind.label => theme.number,
    CodeTokenKind.comment => theme.comment,
    CodeTokenKind.annotation => theme.annotation,
  };

  /// Splits the text at every token, link and find-match boundary; each piece gets its token's color, link pieces
  /// the link style and a tap recognizer, match pieces a background.
  TextSpan _build(CodeTheme theme) {
    _disposeRecognizers();
    final text = widget.text;
    final tokens = widget.tokens;
    final links = widget.links;
    final matches = _matches;
    final children = <InlineSpan>[];
    var t = 0;
    var l = 0;
    var m = 0;
    var i = 0;
    while (i < text.length) {
      while (t < tokens.length && tokens[t].end <= i) {
        t++;
      }
      while (l < links.length && links[l].end <= i) {
        l++;
      }
      while (m < matches.length && matches[m].$2 <= i) {
        m++;
      }
      final token = t < tokens.length && tokens[t].start <= i ? tokens[t] : null;
      final link = l < links.length && links[l].start <= i ? links[l] : null;
      final inMatch = m < matches.length && matches[m].$1 <= i;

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
      if (inMatch) {
        end = end < matches[m].$2 ? end : matches[m].$2;
      } else if (m < matches.length && matches[m].$1 < end) {
        end = matches[m].$1;
      }
      if (end <= i) end = i + 1;

      final piece = text.substring(i, end);
      final background = inMatch ? theme.revealHighlight : null;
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
                    backgroundColor: background,
                    decoration: TextDecoration.underline,
                    decorationStyle: TextDecorationStyle.dotted,
                    decorationColor: theme.lineNumber,
                  )
                : TextStyle(
                    color: theme.typeName,
                    backgroundColor: background,
                    decoration: TextDecoration.underline,
                    decorationColor: theme.typeName.withValues(alpha: 0.5),
                  ),
          ),
        );
      } else if (token != null || background != null) {
        children.add(
          TextSpan(
            text: piece,
            style: TextStyle(color: token == null ? null : _colorOf(token.kind, theme), backgroundColor: background),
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
    final outline = codeTheme.revealHighlight.withValues(alpha: 1);

    final code = CodeScrollView(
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
              key: _stackKey,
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
                // The current find match: outlined on top (the glyphs stay visible).
                for (final (index, box) in _currentBoxes.indexed)
                  Positioned.fromRect(
                    key: index == 0 ? const Key('codeView.find.current') : null,
                    rect: box.inflate(1),
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(color: outline, width: 1.5),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): _openFind,
        const SingleActivator(LogicalKeyboardKey.keyG, control: true): _openGoToLine,
        const SingleActivator(LogicalKeyboardKey.f3): () => _step(1),
        const SingleActivator(LogicalKeyboardKey.f3, shift: true): () => _step(-1),
        const SingleActivator(LogicalKeyboardKey.escape): _closeFind,
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_findOpen && widget.showFindBar) ...[
            FindBar(
              controller: _findText,
              focusNode: _findFocus,
              query: _query,
              matchCount: _matches.length,
              current: _current,
              error: _findError,
              onChanged: _onQueryChanged,
              onStep: _step,
              onClose: _closeFind,
            ),
            const Divider(height: 1),
          ],
          if (_goToLineOpen) ...[
            _GoToLineBar(
              controller: _lineText,
              focusNode: _lineFocus,
              lineCount: _lines.length,
              invalid: _lineInvalid,
              onChanged: () {
                if (_lineInvalid) setState(() => _lineInvalid = false);
              },
              onSubmit: _submitGoToLine,
              onClose: _closeGoToLine,
            ),
            const Divider(height: 1),
          ],
          Expanded(
            child: Listener(
              onPointerDown: (_) {
                if (!_codeFocus.hasFocus) _codeFocus.requestFocus();
              },
              child: Focus(focusNode: _codeFocus, child: code),
            ),
          ),
        ],
      ),
    );
  }
}

/// Go-to-line bar of a code view (`Ctrl+G`): line number, *Go*, close. Only digits can be typed; an empty field
/// is invalid.
final class _GoToLineBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final int lineCount;
  final bool invalid;
  final VoidCallback onChanged;
  final VoidCallback onSubmit;
  final VoidCallback onClose;

  const _GoToLineBar({
    required this.controller,
    required this.focusNode,
    required this.lineCount,
    required this.invalid,
    required this.onChanged,
    required this.onSubmit,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Container(
      key: const Key('codeView.goToLine'),
      color: theme.colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(horizontal: Spacing.s, vertical: Spacing.xs),
      child: Row(
        children: [
          Expanded(
            child: CallbackShortcuts(
              bindings: {const SingleActivator(LogicalKeyboardKey.escape): onClose},
              child: SizedBox(
                height: 30,
                child: TextField(
                  key: const Key('codeView.goToLine.field'),
                  controller: controller,
                  focusNode: focusNode,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: theme.textTheme.bodyMedium,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: l10n.goToLineHint(lineCount),
                    prefixIcon: const Icon(Icons.format_list_numbered, size: 16),
                    prefixIconConstraints: const BoxConstraints(minWidth: 28),
                    contentPadding: const EdgeInsets.symmetric(horizontal: Spacing.s, vertical: Spacing.s),
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (_) => onChanged(),
                  onSubmitted: (_) => onSubmit(),
                ),
              ),
            ),
          ),
          const SizedBox(width: Spacing.s),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 72),
            child: Text(
              invalid ? l10n.goToLineInvalid : '',
              key: const Key('codeView.goToLine.error'),
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
            ),
          ),
          TextButton(key: const Key('codeView.goToLine.go'), onPressed: onSubmit, child: Text(l10n.goToLineGo)),
          PopupOwner(
            child: IconButton(
              key: const Key('codeView.goToLine.close'),
              tooltip: l10n.findClose,
              iconSize: 18,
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

/// Find bar of a code view (also of the pinned search results): query, match case · whole words · regex toggles,
/// "3 / 12", previous / next, close. Keys `<keyPrefix>`, `.field`, `.case` / `.words` / `.regex`, `.count`, `.previous`,
/// `.next`, `.close`.
final class FindBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final TextQuery query;
  final int matchCount;
  final int current;
  final String? error;
  final ValueChanged<TextQuery> onChanged;
  final ValueChanged<int> onStep;
  final VoidCallback onClose;

  /// Prefix of the widget keys.
  final String keyPrefix;

  const FindBar({
    required this.controller,
    required this.focusNode,
    required this.query,
    required this.matchCount,
    required this.current,
    required this.error,
    required this.onChanged,
    required this.onStep,
    required this.onClose,
    this.keyPrefix = 'codeView.find',
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = error != null
        ? l10n.searchInvalidRegex
        : query.text.isEmpty
        ? ''
        : matchCount == 0
        ? l10n.findNoMatches
        : l10n.findPosition(current + 1, matchCount);

    return Container(
      key: Key(keyPrefix),
      color: theme.colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(horizontal: Spacing.s, vertical: Spacing.xs),
      child: Row(
        children: [
          Expanded(
            child: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.enter): () => onStep(1),
                const SingleActivator(LogicalKeyboardKey.enter, shift: true): () => onStep(-1),
                const SingleActivator(LogicalKeyboardKey.escape): onClose,
              },
              child: SizedBox(
                height: 30,
                child: TextField(
                  key: Key('$keyPrefix.field'),
                  controller: controller,
                  focusNode: focusNode,
                  autofocus: true,
                  style: theme.textTheme.bodyMedium,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: l10n.findHint,
                    prefixIcon: const Icon(Icons.search, size: 16),
                    prefixIconConstraints: const BoxConstraints(minWidth: 28),
                    contentPadding: const EdgeInsets.symmetric(horizontal: Spacing.s, vertical: Spacing.s),
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (text) => onChanged(query.copyWith(text: text)),
                ),
              ),
            ),
          ),
          const SizedBox(width: Spacing.xs),
          SearchOptionToggles(query: query, onChanged: onChanged, keyPrefix: keyPrefix),
          const SizedBox(width: Spacing.s),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 72),
            child: Text(
              status,
              key: Key('$keyPrefix.count'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: error != null || (matchCount == 0 && query.text.isNotEmpty) ? theme.colorScheme.error : null,
              ),
            ),
          ),
          _iconButton('$keyPrefix.previous', l10n.findPrevious, Icons.keyboard_arrow_up, () => onStep(-1)),
          _iconButton('$keyPrefix.next', l10n.findNext, Icons.keyboard_arrow_down, () => onStep(1)),
          _iconButton('$keyPrefix.close', l10n.findClose, Icons.close, onClose),
        ],
      ),
    );
  }

  Widget _iconButton(String key, String tooltip, IconData icon, VoidCallback onPressed) => PopupOwner(
    child: IconButton(
      key: Key(key),
      tooltip: tooltip,
      iconSize: 18,
      visualDensity: VisualDensity.compact,
      icon: Icon(icon),
      onPressed: onPressed,
    ),
  );
}

/// Match case (`Aa`) · whole words (`W`) · regex (`.*`) toggles of a [TextQuery] (find bar, Find in Files); keys
/// `<keyPrefix>.case` / `.words` / `.regex`.
final class SearchOptionToggles extends StatelessWidget {
  final TextQuery query;
  final ValueChanged<TextQuery> onChanged;
  final String keyPrefix;

  const SearchOptionToggles({required this.query, required this.onChanged, required this.keyPrefix, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget toggle(String key, String label, String tooltip, bool value, TextQuery Function(bool) update) => PopupOwner(
      child: AppTooltip(
        message: tooltip,
        child: Semantics(
          toggled: value,
          child: TextButton(
            key: Key('$keyPrefix.$key'),
            style: TextButton.styleFrom(
              minimumSize: const Size(32, 30),
              padding: const EdgeInsets.symmetric(horizontal: Spacing.xs),
              visualDensity: VisualDensity.compact,
              backgroundColor: value
                  ? Theme.of(context).colorScheme.primary.withValues(alpha: Styling.selectedTabAlpha)
                  : null,
              foregroundColor: Theme.of(context).colorScheme.onSurface,
              textStyle: Theme.of(context).extension<CodeTheme>()!.textStyle.copyWith(fontWeight: FontWeight.w600),
            ),
            onPressed: () => onChanged(update(!value)),
            child: Text(label),
          ),
        ),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        toggle('case', 'Aa', l10n.searchMatchCase, query.matchCase, (v) => query.copyWith(matchCase: v)),
        toggle('words', 'W', l10n.searchWholeWords, query.wholeWords, (v) => query.copyWith(wholeWords: v)),
        toggle('regex', '.*', l10n.searchRegex, query.regex, (v) => query.copyWith(regex: v)),
      ],
    );
  }
}
