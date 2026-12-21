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

  /// Whether [expansion] is shown below the node; `null` = the node has no expand toggle.
  final bool? expanded;

  /// The node's expand toggle (a chevron at its start, key `<key>.expand` when [key] is a `ValueKey<String>`).
  final VoidCallback? onToggle;
  final String? toggleTooltip;

  /// Shown below the node while [expanded], exactly [expansionHeight] high; the nodes below move down.
  final Widget? expansion;
  final double expansionHeight;

  /// Shown at the node's end (e.g. a small icon button; has its own tap).
  final Widget? trailing;

  const GraphNode({
    required this.key,
    required this.label,
    this.detail,
    this.tooltip,
    this.onTap,
    this.tone = GraphNodeTone.normal,
    this.weight = 1,
    this.expanded,
    this.onToggle,
    this.toggleTooltip,
    this.expansion,
    this.expansionHeight = 0,
    this.trailing,
  });

  /// Height of the node plus its shown expansion.
  double get extent =>
      StarGraphView.nodeHeight + (expanded == true && expansion != null ? Spacing.xs + expansionHeight : 0);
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
        // Height of a column: each node plus its expansion, a gap between them.
        double span(List<GraphNode> nodes) =>
            nodes.fold(0.0, (sum, n) => sum + n.extent + Spacing.s) - (nodes.isEmpty ? 0 : Spacing.s);
        final columns = math.max(math.max(span(incoming), span(outgoing)), StarGraphView.nodeHeight);
        final needed = StarGraphView._headerHeight + pad + columns + pad;
        final viewport = constraints.maxHeight.isFinite ? constraints.maxHeight : needed;
        final height = math.max(needed, viewport);
        // The focus stays in the first screen even when a side scrolls.
        const top = StarGraphView._headerHeight + pad;
        final focusY = top + (math.min(height, viewport) - top - pad) / 2 - StarGraphView.nodeHeight / 2;

        const leftX = pad;
        final rightX = width - pad - sideWidth;
        final focusX = hasOutgoing ? (width - focusWidth) / 2 : width - pad - focusWidth;

        /// Top of each node of a column centred on the focus (never above the header).
        List<double> tops(List<GraphNode> nodes) {
          var y = math.max(top, focusY + StarGraphView.nodeHeight / 2 - span(nodes) / 2);
          return [for (final n in nodes) (y, y += n.extent + Spacing.s).$1];
        }

        final inTops = tops(incoming);
        final outTops = tops(outgoing);
        Offset inPos(int i) => Offset(leftX, inTops[i]);
        Offset outPos(int i) => Offset(rightX, outTops[i]);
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

        Iterable<Widget> side(GraphNode n, Offset pos, (bool, int) id) sync* {
          yield Positioned(
            left: pos.dx,
            top: pos.dy,
            width: sideWidth,
            height: StarGraphView.nodeHeight,
            child: MouseRegion(
              onEnter: (_) => setState(() => _hovered = id),
              onExit: (_) => setState(() => _hovered = _hovered == id ? null : _hovered),
              child: GraphNodeBox(node: n, highlighted: _hovered == id),
            ),
          );
          if (n.expanded == true && n.expansion != null) {
            yield Positioned(
              left: pos.dx,
              top: pos.dy + StarGraphView.nodeHeight + Spacing.xs,
              width: sideWidth,
              height: n.expansionHeight,
              child: n.expansion!,
            );
          }
        }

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
                  for (final (i, n) in incoming.indexed) ...side(n, inPos(i), (true, i)),
                  for (final (i, n) in outgoing.indexed) ...side(n, outPos(i), (false, i)),
                  Positioned(
                    left: focusX,
                    top: focusY,
                    width: focusWidth,
                    height: StarGraphView.nodeHeight,
                    child: GraphNodeBox(node: widget.focus, focus: true),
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

/// The box of a [GraphNode] (also used by other graphs): label + detail, tone colours, optional expand toggle.
final class GraphNodeBox extends StatelessWidget {
  final GraphNode node;
  final bool focus;
  final bool highlighted;

  const GraphNodeBox({required this.node, this.focus = false, this.highlighted = false, super.key});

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
          padding: EdgeInsets.only(
            left: node.expanded == null ? Spacing.s : 0,
            right: node.trailing == null ? Spacing.s : 0,
          ),
          child: Row(
            children: [
              if (node.expanded case final expanded?)
                PopupOwner(
                  child: IconButton(
                    key: switch (node.key) {
                      ValueKey<String>(:final value) => Key('$value.expand'),
                      _ => null,
                    },
                    tooltip: node.toggleTooltip,
                    iconSize: 16,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                    icon: Icon(expanded ? Icons.expand_more : Icons.chevron_right),
                    onPressed: node.onToggle,
                  ),
                ),
              Expanded(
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
              ?node.trailing,
            ],
          ),
        ),
      ),
    );
    final tooltip = node.tooltip;
    // Own semantics node: the expand toggle inside has a tooltip too (TD-1).
    return tooltip == null
        ? box
        : PopupOwner(
            child: AppTooltip(message: tooltip, child: box),
          );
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
