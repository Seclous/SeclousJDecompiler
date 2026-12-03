import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Scrolls code / text in both directions: long lines scroll horizontally instead of wrapping.
///
/// Both scrollbars stay pinned to the viewport edges (the vertical one is not scrolled away with the
/// content, the horizontal one is not at the end of the content). Mouse wheel scrolls vertically,
/// Shift + wheel (or a trackpad) horizontally. Both controllers are explicit: desktop has no implicit
/// `PrimaryScrollController`, and a controller-less `Scrollbar` throws on every mouse-wheel scroll.
///
/// Scroll offsets survive the view being rebuilt from scratch when an ancestor has a [PageStorageKey]
/// (e.g. one per open class and sub-tab): both offsets are then kept in the route's [PageStorage] under
/// that key. Without one nothing is kept, so unrelated code views never share offsets.
final class CodeScrollView extends StatefulWidget {
  /// Width of the content (widest line + horizontal padding); the viewport width if that is wider.
  final double contentWidth;

  /// Builds the vertical scroll view; it must use [vertical] as its controller.
  final Widget Function(BuildContext context, ScrollController vertical) builder;

  /// Key of the horizontal scroll view.
  final Key? horizontalKey;

  const CodeScrollView({required this.contentWidth, required this.builder, this.horizontalKey, super.key});

  /// Width of the widest of [lines] in [style], plus a little slack so measuring differences never wrap
  /// the widest line. Only the longest lines (by UTF-16 length) are measured, which keeps this cheap for
  /// millions of lines; with a monospace font the longest line is the widest one.
  static double linesWidth(BuildContext context, Iterable<String> lines, TextStyle style) {
    const candidates = 8;
    final longest = <String>[];
    for (final line in lines) {
      if (longest.length < candidates) {
        longest.add(line);
        longest.sort((a, b) => b.length - a.length);
      } else if (line.length > longest.last.length) {
        longest[candidates - 1] = line;
        longest.sort((a, b) => b.length - a.length);
      }
    }
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.maybeOf(context) ?? TextDirection.ltr;
    var width = 0.0;
    for (final line in longest) {
      final painter = TextPainter(
        text: TextSpan(text: line, style: style),
        textDirection: textDirection,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();
      width = math.max(width, painter.width);
      painter.dispose();
    }
    final slack = textScaler.scale(style.fontSize ?? 14) * 2;
    return width.ceilToDouble() + slack;
  }

  @override
  State<CodeScrollView> createState() => _CodeScrollViewState();
}

final class _CodeScrollViewState extends State<CodeScrollView> {
  final _vertical = ScrollController();
  final _horizontal = ScrollController();

  @override
  void dispose() {
    _vertical.dispose();
    _horizontal.dispose();
    super.dispose();
  }

  static const _horizontalStorageKey = PageStorageKey<String>('codeScroll.horizontal');
  static const _verticalStorageKey = PageStorageKey<String>('codeScroll.vertical');

  /// Whether an ancestor below the nearest [PageStorage] has a [PageStorageKey].
  static bool _hasStorageKey(BuildContext context) {
    var found = false;
    context.visitAncestorElements((element) {
      final widget = element.widget;
      if (widget.key is PageStorageKey) found = true;
      return !found && widget is! PageStorage;
    });
    return found;
  }

  @override
  Widget build(BuildContext context) {
    final keep = _hasStorageKey(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.max(constraints.maxWidth, widget.contentWidth);
        return ScrollConfiguration(
          // The explicit scrollbars below replace the automatic desktop ones (no duplicates).
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: Scrollbar(
            controller: _vertical,
            thumbVisibility: true,
            // The vertical scroll view sits inside the horizontal one.
            notificationPredicate: (n) => n.depth == 1 && n.metrics.axis == Axis.vertical,
            child: Scrollbar(
              controller: _horizontal,
              thumbVisibility: true,
              notificationPredicate: (n) => n.depth == 0 && n.metrics.axis == Axis.horizontal,
              // Distinct storage keys: the horizontal and the vertical offset are stored separately.
              child: KeyedSubtree(
                key: keep ? _horizontalStorageKey : null,
                child: SingleChildScrollView(
                  key: widget.horizontalKey,
                  controller: _horizontal,
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: width,
                    height: constraints.maxHeight,
                    child: KeyedSubtree(
                      key: keep ? _verticalStorageKey : null,
                      child: Builder(builder: (context) => widget.builder(context, _vertical)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
