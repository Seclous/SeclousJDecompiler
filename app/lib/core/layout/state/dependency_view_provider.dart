import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/layout/domain/dependency_view_mode.dart';

/// ViewModel of the dependency view mode, shared by every dependency view. Kept for the session only:
/// each start shows the graph again (the default).
final class DependencyViewModeNotifier extends Notifier<DependencyViewMode> {
  @override
  DependencyViewMode build() => DependencyViewMode.graph;

  void select(DependencyViewMode mode) => state = mode;
}

final dependencyViewModeProvider = NotifierProvider<DependencyViewModeNotifier, DependencyViewMode>(
  DependencyViewModeNotifier.new,
);
