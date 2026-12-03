import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Guards the workaround for the Flutter 3.50 `OverlayPortal` semantics bug (arc42 §11, TD-1).
extension OverlaySemanticsCheck on WidgetTester {
  /// Fails if an on-stage [OverlayPortal] (Tooltip, MenuAnchor, `IconButton.tooltip`, …) does not own a
  /// semantics node of its own.
  ///
  /// `OverlayPortal` tags its child with `Semantics(traversalParentIdentifier: <its State>)`; that config is
  /// merged into the nearest ancestor node, which keeps only the **first** such identifier. A popup whose
  /// identifier was dropped (or whose node is merged into its parent and therefore never sent) becomes an
  /// orphan in the engine's accessibility tree ("Failed to update ui::AXTree … will not be in the tree").
  /// The check needs no open popup: each portal's State must be the identifier of an unmerged node.
  ///
  /// With [within], only the portals inside it are checked: a modal dialog blocks the semantics of the routes below
  /// it (their nodes aren't sent at all), so check the dialog alone.
  Future<void> expectOverlayPortalsOwnSemanticsNodes({Finder? within}) async {
    final handle = ensureSemantics();
    try {
      await pump();
      final byIdentifier = <Object, List<SemanticsNode>>{};
      void collect(PipelineOwner owner) {
        void walk(SemanticsNode node) {
          final identifier = node.traversalParentIdentifier;
          if (identifier != null) (byIdentifier[identifier] ??= []).add(node);
          node.visitChildren((child) {
            walk(child);
            return true;
          });
        }

        final root = owner.semanticsOwner?.rootSemanticsNode;
        if (root != null) walk(root);
        owner.visitChildren(collect);
      }

      collect(binding.rootPipelineOwner);

      final problems = <String>[];
      for (final element
          in (within == null
                  ? find.byType(OverlayPortal)
                  : find.descendant(of: within, matching: find.byType(OverlayPortal)))
              .evaluate()) {
        final state = (element as StatefulElement).state;
        final nodes = byIdentifier[state] ?? const [];
        final String? problem;
        if (nodes.isEmpty) {
          problem = 'shares its semantics node with another popup owner (identifier dropped)';
        } else if (nodes.every((n) => n.isMergedIntoParent)) {
          problem = 'is merged into its parent node (never sent to the engine)';
        } else {
          problem = null;
        }
        if (problem != null) problems.add('OverlayPortal $problem:\n    ${element.debugGetCreatorChain(12)}');
      }
      expect(
        problems,
        isEmpty,
        reason: 'Wrap each popup owner in its own semantics node (AppTooltip / PopupOwner in lib/presentation/common/widgets/popup_owner.dart).',
      );
    } finally {
      handle.dispose();
    }
  }
}
