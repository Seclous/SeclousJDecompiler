/// Browser-style navigation history: the current location plus the ones before and after it.
///
/// [push] records a navigation (and drops the forward entries), [replace] updates the current
/// location in place (state that isn't a navigation of its own, such as the selected sub-tab).
final class NavigationHistory<T> {
  /// Oldest entries are dropped beyond this many.
  static const maxEntries = 100;

  final List<T> _entries;
  int _index = 0;

  NavigationHistory(T initial) : _entries = [initial];

  T get current => _entries[_index];

  /// Entries before the current one, most recent first.
  Iterable<T> get past => _entries.take(_index).toList().reversed;

  bool get canGoBack => _index > 0;

  bool get canGoForward => _index < _entries.length - 1;

  /// Makes [location] the current entry after the current one; entries ahead of it are dropped.
  void push(T location) {
    _entries
      ..removeRange(_index + 1, _entries.length)
      ..add(location);
    if (_entries.length > maxEntries) _entries.removeAt(0);
    _index = _entries.length - 1;
  }

  /// Replaces the current entry.
  void replace(T location) => _entries[_index] = location;

  /// Steps back and returns the new current entry, or `null` at the start.
  T? back() => canGoBack ? _entries[--_index] : null;

  /// Steps forward and returns the new current entry, or `null` at the end.
  T? forward() => canGoForward ? _entries[++_index] : null;
}
