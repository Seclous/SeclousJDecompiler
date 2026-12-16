import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/core/layout/state/pane_layout_provider.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';

/// Which side of the main content a [ResizablePane] sits on (the drag handle faces the content).
enum PaneSide {
  left,
  right,
  top,
  bottom;

  /// Top / bottom panes are resized vertically (their "width" is a height).
  bool get isVertical => this == top || this == bottom;

  /// `+1` when a positive pointer / arrow offset (right, down) grows the pane.
  int get growSign => this == left || this == top ? 1 : -1;
}

/// A side pane with a draggable divider towards the main content, for use as a child of a `Row` (left / right) or a
/// `Column` (top / bottom: every "width" is then a height).
///
/// The handle replaces the usual `Spacing.m` gap. Drag (or focus + ←/→, ↑/↓ for top / bottom) to resize, double-click to
/// reset. Widths are remembered per [id] across restarts (`paneLayoutProvider`); a saved width is
/// clamped to [minWidth]–[maxWidth] for display but not overwritten, so a narrower window doesn't
/// lose it.
final class ResizablePane extends ConsumerStatefulWidget {
  /// Stable id, e.g. `classView.tree`; also the key prefix (`pane.<id>.handle`).
  final String id;
  final PaneSide side;
  final double defaultWidth;
  final double minWidth;

  /// Typically derived from the available width so the main content keeps room.
  final double maxWidth;
  final Widget child;

  const ResizablePane({
    required this.id,
    required this.side,
    required this.defaultWidth,
    required this.minWidth,
    required this.maxWidth,
    required this.child,
    super.key,
  });

  /// Width change per arrow-key press.
  static const keyboardStep = 16.0;

  @override
  ConsumerState<ResizablePane> createState() => _ResizablePaneState();
}

final class _ResizablePaneState extends ConsumerState<ResizablePane> {
  /// Width while dragging; `null` otherwise (then the saved/default width applies).
  double? _dragWidth;

  /// Width at drag start; the drag width is computed from the total pointer offset (not summed deltas),
  /// so overshooting min/max and coming back doesn't drift away from the pointer.
  double _dragStartWidth = 0;

  double _clamp(double width) => width.clamp(widget.minWidth, math.max(widget.minWidth, widget.maxWidth));

  double _widthFrom(Map<String, double>? saved) => _clamp(_dragWidth ?? saved?[widget.id] ?? widget.defaultWidth);

  void _save(double? width) => ref.read(paneLayoutProvider.notifier).setWidth(widget.id, width);

  /// Moves the divider by [dx] (positive = right / down). Reads the current state, not the last build, so
  /// several key presses within one frame add up.
  void _step(double dx) {
    final width = _widthFrom(ref.read(paneLayoutProvider).value);
    _save(_clamp(width + widget.side.growSign * dx));
  }

  @override
  Widget build(BuildContext context) {
    final width = _widthFrom(ref.watch(paneLayoutProvider).value);
    final handle = _ResizeHandle(
      key: Key('pane.${widget.id}.handle'),
      vertical: widget.side.isVertical,
      dragging: _dragWidth != null,
      onDragStart: () => setState(() => _dragWidth = _dragStartWidth = width),
      onDragUpdate: (offset) => setState(() {
        _dragWidth = _clamp(_dragStartWidth + widget.side.growSign * offset);
      }),
      onDragEnd: () {
        final result = _dragWidth;
        setState(() => _dragWidth = null);
        if (result != null) _save(result);
      },
      onReset: () => _save(null),
      onStep: (direction) => _step(direction * ResizablePane.keyboardStep),
    );
    final vertical = widget.side.isVertical;
    final pane = SizedBox(
      key: Key('pane.${widget.id}'),
      width: vertical ? null : width,
      height: vertical ? width : null,
      child: widget.child,
    );
    return Flex(
      direction: vertical ? Axis.vertical : Axis.horizontal,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: widget.side.growSign > 0 ? [pane, handle] : [handle, pane],
    );
  }
}

final class _ResizeHandle extends StatefulWidget {
  /// Resizes along the vertical axis (top / bottom pane).
  final bool vertical;
  final bool dragging;
  final VoidCallback onDragStart;

  /// Pointer offset along the axis since the drag started (positive = right / down).
  final ValueChanged<double> onDragUpdate;
  final VoidCallback onDragEnd;
  final VoidCallback onReset;

  /// `+1` = arrow right / down, `-1` = arrow left / up (screen direction, like a drag).
  final ValueChanged<int> onStep;

  const _ResizeHandle({
    required this.vertical,
    required this.dragging,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
    required this.onReset,
    required this.onStep,
    super.key,
  });

  @override
  State<_ResizeHandle> createState() => _ResizeHandleState();
}

final class _ResizeHandleState extends State<_ResizeHandle> {
  bool _hovered = false;
  bool _focused = false;
  double _dragStart = 0;

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == (widget.vertical ? LogicalKeyboardKey.arrowUp : LogicalKeyboardKey.arrowLeft)) {
      widget.onStep(-1);
    } else if (key == (widget.vertical ? LogicalKeyboardKey.arrowDown : LogicalKeyboardKey.arrowRight)) {
      widget.onStep(1);
    } else if (key == LogicalKeyboardKey.home) {
      widget.onReset();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  double _along(Offset position) => widget.vertical ? position.dy : position.dx;

  void _start(DragStartDetails details) {
    _dragStart = _along(details.globalPosition);
    widget.onDragStart();
  }

  void _update(DragUpdateDetails details) => widget.onDragUpdate(_along(details.globalPosition) - _dragStart);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final active = _hovered || _focused || widget.dragging;
    final vertical = widget.vertical;
    final bar = Container(
      width: vertical ? (active ? double.infinity : 32) : (active ? 2 : 4),
      height: vertical ? (active ? 2 : 4) : (active ? double.infinity : 32),
      decoration: BoxDecoration(
        color: active ? scheme.primary : scheme.outlineVariant,
        borderRadius: BorderRadius.circular(2),
      ),
    );
    return Semantics(
      label: context.l10n.commonResizePane,
      child: AppTooltip(
        message: context.l10n.commonResizePane,
        waitDuration: const Duration(milliseconds: 800),
        child: Focus(
          onKeyEvent: _onKey,
          onFocusChange: (focused) => setState(() => _focused = focused),
          child: MouseRegion(
            cursor: vertical ? SystemMouseCursors.resizeRow : SystemMouseCursors.resizeColumn,
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              // `down`: offsets are measured from the pointer-down position, so the pane follows the
              // pointer exactly instead of losing the drag slop.
              dragStartBehavior: DragStartBehavior.down,
              onHorizontalDragStart: vertical ? null : _start,
              onHorizontalDragUpdate: vertical ? null : _update,
              onHorizontalDragEnd: vertical ? null : (_) => widget.onDragEnd(),
              onHorizontalDragCancel: vertical ? null : widget.onDragEnd,
              onVerticalDragStart: vertical ? _start : null,
              onVerticalDragUpdate: vertical ? _update : null,
              onVerticalDragEnd: vertical ? (_) => widget.onDragEnd() : null,
              onVerticalDragCancel: vertical ? widget.onDragEnd : null,
              onDoubleTap: widget.onReset,
              child: SizedBox(
                width: vertical ? null : Spacing.m,
                height: vertical ? Spacing.m : null,
                child: Center(child: bar),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
