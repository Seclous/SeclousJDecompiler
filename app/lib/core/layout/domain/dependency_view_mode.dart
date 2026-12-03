/// How dependencies are shown (archive *Dependencies* sub-tab, class view *Usages*).
enum DependencyViewMode {
  /// Star graph: users ← focus → used (default).
  graph,

  /// The lists.
  list,
}
