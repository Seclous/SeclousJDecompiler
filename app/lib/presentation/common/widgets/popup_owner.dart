import 'package:material_ui/material_ui.dart';

/// Gives a popup owner ([Tooltip], [MenuAnchor], an `IconButton` with a `tooltip`, …) a semantics node of
/// its own.
///
/// Workaround for a Flutter 3.50 bug (arc42 §11, TD-1): every `OverlayPortal` tags its child with
/// `Semantics(traversalParentIdentifier:)`. That annotation is merged into the nearest ancestor semantics
/// node, which keeps only the **first** identifier (`SemanticsConfiguration.absorb` uses `??=`). The popup
/// of every other owner merged into the same node then has no parent in the engine's accessibility tree, and
/// on Windows the engine logs "Failed to update ui::AXTree … will not be in the tree and is not the new
/// root" on every later update. A container node per owner keeps the identifiers apart.
///
/// Wrap exactly one popup owner per [PopupOwner]; nested owners (e.g. a `MenuAnchor` whose button has a
/// tooltip) each need their own. `test/helpers/overlay_semantics.dart` checks this in the screen tests.
/// Remove once the Flutter bug is fixed (see TD-1).
final class PopupOwner extends StatelessWidget {
  final Widget child;

  const PopupOwner({required this.child, super.key});

  @override
  Widget build(BuildContext context) => Semantics(container: true, child: child);
}

/// A [Tooltip] in its own semantics node ([PopupOwner]). Use this instead of [Tooltip] (architecture test).
final class AppTooltip extends StatelessWidget {
  final String message;
  final Duration? waitDuration;
  final Widget child;

  const AppTooltip({required this.message, required this.child, this.waitDuration, super.key});

  @override
  Widget build(BuildContext context) {
    final tooltip = Tooltip(message: message, waitDuration: waitDuration, child: child);
    // An empty message builds no OverlayPortal, so no extra node is needed.
    return message.isEmpty ? tooltip : PopupOwner(child: tooltip);
  }
}
