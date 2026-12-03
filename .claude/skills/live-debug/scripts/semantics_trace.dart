// TEMPORARY (live-debug skill) — copied to app/lib/debug_semantics_trace.dart for one debugging session.
// Delete it and its call in main.dart afterwards.
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

/// After every frame (i.e. after the semantics flush), diffs the framework's semantics tree against the
/// previous frame and appends added (+), removed (-) and moved (>) nodes to [path].
///
/// Writes synchronously: an un-awaited `IOSink.flush()` per frame throws "StreamSink is bound to a stream".
void installSemanticsTrace(String path) {
  final file = File(path).openSync(mode: FileMode.write);
  void writeln(String s) => file.writeStringSync('$s\n');
  writeln('# semantics trace started ${DateTime.now().toIso8601String()}');
  var known = <int, (int?, String)>{};
  var frame = 0;

  String describe(SemanticsNode n) {
    final d = n.getSemanticsData();
    String cut(String s) => s.length > 60 ? '${s.substring(0, 60)}…' : s;
    return [
      if (d.label.isNotEmpty) 'label="${cut(d.label)}"',
      if (d.tooltip.isNotEmpty) 'tooltip="${cut(d.tooltip)}"',
      if (d.value.isNotEmpty) 'value="${cut(d.value)}"',
      'rect=${n.rect.left.toStringAsFixed(0)},${n.rect.top.toStringAsFixed(0)} '
          '${n.rect.width.toStringAsFixed(0)}x${n.rect.height.toStringAsFixed(0)}',
      if (n.isMergedIntoParent) 'MERGED',
      if (n.mergeAllDescendantsIntoThisNode) 'mergesChildren',
      if (n.isInvisible) 'invisible',
      if (n.traversalParentIdentifier != null) 'traversalParent',
      if (n.traversalChildIdentifier != null) 'traversalChild',
      'children=${n.childrenCount}',
    ].join(' ');
  }

  void collectOwner(PipelineOwner owner, Map<int, (int?, String)> out) {
    void walk(SemanticsNode node, int? parent) {
      out[node.id] = (parent, describe(node));
      node.visitChildren((c) {
        walk(c, node.id);
        return true;
      });
    }

    final root = owner.semanticsOwner?.rootSemanticsNode;
    if (root != null) walk(root, null);
    owner.visitChildren((child) => collectOwner(child, out));
  }

  // Persistent callbacks registered after the binding's own run after drawFrame, i.e. after flushSemantics.
  SchedulerBinding.instance.addPersistentFrameCallback((_) {
    frame++;
    final current = <int, (int?, String)>{};
    collectOwner(RendererBinding.instance.rootPipelineOwner, current);
    final lines = <String>[];
    for (final e in current.entries) {
      final old = known[e.key];
      if (old == null) {
        lines.add('  + #${e.key} parent=#${e.value.$1} ${e.value.$2}');
      } else if (old.$1 != e.value.$1) {
        lines.add('  > #${e.key} MOVED parent #${old.$1} -> #${e.value.$1} ${e.value.$2}');
      }
    }
    for (final e in known.entries) {
      if (!current.containsKey(e.key)) lines.add('  - #${e.key} (was parent=#${e.value.$1} ${e.value.$2})');
    }
    known = current;
    if (lines.isNotEmpty) {
      writeln('frame $frame ${DateTime.now().toIso8601String()} nodes=${current.length}');
      lines.forEach(writeln);
    }
  });
}
