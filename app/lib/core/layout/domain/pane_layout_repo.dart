/// Widths of resizable side panes, keyed by a stable pane id (e.g. `classView.tree`).
///
/// App-wide (not per workspace): a layout preference like the theme.
abstract interface class PaneLayoutRepo {
  /// Saved widths in logical pixels; panes without an entry use their default width.
  Future<Map<String, double>> load();

  /// `null` forgets the width (back to the default).
  Future<void> saveWidth(String paneId, double? width);

  /// Forgets every saved width (all panes back to their defaults).
  Future<void> clear();
}
