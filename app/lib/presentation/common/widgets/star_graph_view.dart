import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/layout/domain/dependency_view_mode.dart';
import 'package:seclous_jdecompiler/core/layout/state/dependency_view_provider.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';

/// How a [GraphNode] is drawn.
enum GraphNodeTone {
  normal,

  /// Secondary (e.g. JDK classes, "+N more").
  muted,

  /// Needs attention (unresolved references).
  warning,
}

/// A node of a [StarGraphView].
final class GraphNode {
  final Key key;
  final String label;

  /// Second, smaller line (package, archive, counts).
  final String? detail;
  final String? tooltip;
  final VoidCallback? onTap;
  final GraphNodeTone tone;

  /// Strength of the node's edge (e.g. reference count); the edge gets thicker with it (logarithmic).
  final int weight;

  const GraphNode({
    required this.key,
    required this.label,
    this.detail,
    this.tooltip,
    this.onTap,
    this.tone = GraphNodeTone.normal,
    this.weight = 1,
  });
}

/// A dependency graph around one focus node: [incoming] nodes on the left point at the [focus] (they use
/// it), the focus points at the [outgoing] nodes on the right (it uses them). Edges are curves with arrow
/// heads, thicker for heavier [GraphNode.weight]s; hovering a node highlights its edge. Each side shows at
/// most [maxPerSide] nodes, the rest is one "+N more" node ([moreLabel], [onMore]). Scrolls vertically when
/// a side doesn't fit.
final class StarGraphView extends StatefulWidget {
  /// Key prefix: the canvas is `<id>`, the "+N more" nodes `<id>.more.incoming` / `<id>.more.outgoing`.
  final String id;
  final GraphNode focus;
  final List<GraphNode> incoming;
  final List<GraphNode> outgoing;

  /// Column headers.
  final String incomingTitle;
  final String? outgoingTitle;
  final int maxPerSide;
  final String Function(int count) moreLabel;
  final VoidCallback onMore;

  const StarGraphView({
    required this.id,
    required this.focus,
    required this.incoming,
    required this.incomingTitle,
    required this.moreLabel,
    required this.onMore,
    this.outgoing = const [],
    this.outgoingTitle,
    this.maxPerSide = 40,
    super.key,
  });

  static const nodeHeight = 44.0;
  static const _pitch = nodeHeight + Spacing.s;
  static const _headerHeight = 28.0;
  static const _padding = Spacing.l;

  @override
  State<StarGraphView> createState() => _StarGraphViewState();
}

final class _StarGraphViewState extends State<StarGraphView> {
  final _scroll = ScrollController();

  /// Hovered side node: (`true` = incoming, index).
  (bool, int)? _hovered;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  List<GraphNode> _cap(List<GraphNode> nodes, String side) {
    if (nodes.length <= widget.maxPerSide) return nodes;
    final shown = widget.maxPerSide - 1;
    return [
      ...nodes.take(shown),
      GraphNode(
        key: ValueKey('${widget.id}.more.$side'),
        label: widget.moreLabel(nodes.length - shown),
        tone: GraphNodeTone.muted,
        onTap: widget.onMore,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = theme.extension<StatusTheme>()!;
    final incoming = _cap(widget.incoming, 'incoming');
    final outgoing = _cap(widget.outgoing, 'outgoing');
    final hasOutgoing = widget.outgoingTitle != null;

    return LayoutBuilder(
      builder: (context, constraints) {
        const pad = StarGraphView._padding;
        final width = math.max(constraints.maxWidth, 360.0);
        final sideWidth = (width * 0.3).clamp(120.0, 300.0);
        final focusWidth = (width * 0.24).clamp(120.0, 280.0);
        final rows = math.max(math.max(incoming.length, outgoing.length), 1);
        final needed = StarGraphView._headerHeight + pad + rows * StarGraphView._pitch + pad;
        final viewport = constraints.maxHeight.isFinite ? constraints.maxHeight : needed;
        final height = math.max(needed, viewport);
        // The focus stays in the first screen even when a side scrolls.
        const top = StarGraphView._headerHeight + pad;
        final focusY = top + (math.min(height, viewport) - top - pad) / 2 - StarGraphView.nodeHeight / 2;

        const leftX = pad;
        final rightX = width - pad - sideWidth;
        final focusX = hasOutgoing ? (width - focusWidth) / 2 : width - pad - focusWidth;

        double columnStart(int count) {
          final span = count * StarGraphView._pitch - Spacing.s;
          return math.max(top, focusY + StarGraphView.nodeHeight / 2 - span / 2);
        }

        final inStart = columnStart(incoming.length);
        final outStart = columnStart(outgoing.length);
        Offset inPos(int i) => Offset(leftX, inStart + i * StarGraphView._pitch);
        Offset outPos(int i) => Offset(rightX, outStart + i * StarGraphView._pitch);
        const mid = StarGraphView.nodeHeight / 2;

        Color edgeColor(GraphNode n) => n.tone == GraphNodeTone.warning
            ? status.warning.withValues(alpha: 0.7)
            : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.45);
        final edges = [
          for (final (i, n) in incoming.indexed)
            _Edge(
              from: inPos(i) + Offset(sideWidth, mid),
              to: Offset(focusX, focusY + mid),
              weight: n.weight,
              color: edgeColor(n),
              highlighted: _hovered == (true, i),
            ),
          for (final (i, n) in outgoing.indexed)
            _Edge(
              from: Offset(focusX + focusWidth, focusY + mid),
              to: outPos(i) + const Offset(0, mid),
              weight: n.weight,
              color: edgeColor(n),
              highlighted: _hovered == (false, i),
            ),
        ];

        Widget title(String text, double x, TextAlign align) => Positioned(
          left: x,
          top: pad / 2,
          width: sideWidth,
          height: StarGraphView._headerHeight,
          child: Text(
            text,
            textAlign: align,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        );

        Widget side(GraphNode n, Offset pos, (bool, int) id) => Positioned(
          left: pos.dx,
          top: pos.dy,
          width: sideWidth,
          height: StarGraphView.nodeHeight,
          child: MouseRegion(
            onEnter: (_) => setState(() => _hovered = id),
            onExit: (_) => setState(() => _hovered = _hovered == id ? null : _hovered),
            child: _NodeBox(node: n, highlighted: _hovered == id),
          ),
        );

        return Scrollbar(
          controller: _scroll,
          child: SingleChildScrollView(
            controller: _scroll,
            child: SizedBox(
              key: ValueKey(widget.id),
              width: width,
              height: height,
              child: Stack(
                children: [
                  Positioned.fill(child: CustomPaint(painter: _EdgePainter(edges, theme.colorScheme.primary))),
                  title(widget.incomingTitle, leftX, TextAlign.start),
                  if (widget.outgoingTitle case final t?) title(t, rightX, TextAlign.end),
                  for (final (i, n) in incoming.indexed) side(n, inPos(i), (true, i)),
                  for (final (i, n) in outgoing.indexed) side(n, outPos(i), (false, i)),
                  Positioned(
                    left: focusX,
                    top: focusY,
                    width: focusWidth,
                    height: StarGraphView.nodeHeight,
                    child: _NodeBox(node: widget.focus, focus: true),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

final class _NodeBox extends StatelessWidget {
  final GraphNode node;
  final bool focus;
  final bool highlighted;

  const _NodeBox({required this.node, this.focus = false, this.highlighted = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final status = theme.extension<StatusTheme>()!;
    final mono = theme.extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    final (Color border, Color? labelColor, Color background) = switch (node.tone) {
      _ when focus => (scheme.primary, null, scheme.primaryContainer),
      GraphNodeTone.warning => (status.warning, status.warning, scheme.surface),
      GraphNodeTone.muted => (scheme.outlineVariant, scheme.onSurfaceVariant, scheme.surfaceContainerHighest),
      GraphNodeTone.normal => (
        highlighted ? scheme.primary : scheme.outlineVariant,
        node.onTap == null ? null : scheme.primary,
        scheme.surface,
      ),
    };
    final detail = node.detail;
    final box = Material(
      key: node.key,
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: border, width: focus || highlighted ? 2 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: node.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.s),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                node.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: mono.copyWith(
                  color: focus ? scheme.onPrimaryContainer : labelColor,
                  fontWeight: focus ? FontWeight.w600 : null,
                ),
              ),
              if (detail != null)
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: focus ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    final tooltip = node.tooltip;
    return tooltip == null ? box : AppTooltip(message: tooltip, child: box);
  }
}

final class _Edge {
  final Offset from;
  final Offset to;
  final int weight;
  final Color color;
  final bool highlighted;

  const _Edge({
    required this.from,
    required this.to,
    required this.weight,
    required this.color,
    required this.highlighted,
  });

  /// 1 px for a single reference, up to 3.5 px.
  double get strokeWidth => 1 + math.min(2.5, math.log(math.max(weight, 1)) / math.ln10);

  @override
  bool operator ==(Object other) =>
      other is _Edge &&
      other.from == from &&
      other.to == to &&
      other.weight == weight &&
      other.color == color &&
      other.highlighted == highlighted;

  @override
  int get hashCode => Object.hash(from, to, weight, color, highlighted);
}

final class _EdgePainter extends CustomPainter {
  final List<_Edge> edges;
  final Color highlight;

  const _EdgePainter(this.edges, this.highlight);

  @override
  void paint(Canvas canvas, Size size) {
    // Highlighted edges last, so they're drawn on top.
    for (final e in [...edges.where((e) => !e.highlighted), ...edges.where((e) => e.highlighted)]) {
      final color = e.highlighted ? highlight : e.color;
      final width = e.highlighted ? e.strokeWidth + 1 : e.strokeWidth;
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..isAntiAlias = true;
      const arrow = 7.0;
      final end = e.to - const Offset(arrow, 0);
      final dx = (end.dx - e.from.dx) / 2;
      final path = Path()
        ..moveTo(e.from.dx, e.from.dy)
        ..cubicTo(e.from.dx + dx, e.from.dy, end.dx - dx, end.dy, end.dx, end.dy);
      canvas.drawPath(path, paint);
      final head = Path()
        ..moveTo(e.to.dx, e.to.dy)
        ..lineTo(end.dx, end.dy - arrow / 2 - width / 2)
        ..lineTo(end.dx, end.dy + arrow / 2 + width / 2)
        ..close();
      canvas.drawPath(head, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_EdgePainter old) => old.highlight != highlight || !_listEquals(old.edges, edges);

  static bool _listEquals(List<_Edge> a, List<_Edge> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Graph / List switch of the dependency views; the mode (`dependencyViewModeProvider`) is shared by all of
/// them. Keys `dependencyView.graph` / `dependencyView.list`.
final class DependencyViewSwitch extends ConsumerWidget {
  const DependencyViewSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return SegmentedButton<DependencyViewMode>(
      key: const Key('dependencyView'),
      showSelectedIcon: false,
      style: const ButtonStyle(visualDensity: VisualDensity.compact),
      segments: [
        ButtonSegment(
          value: DependencyViewMode.graph,
          icon: const Icon(Icons.hub_outlined, size: 16),
          label: Text(l10n.dependencyViewGraph, key: const Key('dependencyView.graph')),
        ),
        ButtonSegment(
          value: DependencyViewMode.list,
          icon: const Icon(Icons.view_list_outlined, size: 16),
          label: Text(l10n.dependencyViewList, key: const Key('dependencyView.list')),
        ),
      ],
      selected: {ref.watch(dependencyViewModeProvider)},
      onSelectionChanged: (s) => ref.read(dependencyViewModeProvider.notifier).select(s.first),
    );
  }
}
