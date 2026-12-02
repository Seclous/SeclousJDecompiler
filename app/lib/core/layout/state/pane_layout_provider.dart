import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/layout/data/pane_layout_repo_impl.dart';

/// ViewModel for the widths of resizable side panes (`ResizablePane`).
final class PaneLayoutNotifier extends AsyncNotifier<Map<String, double>> {
  @override
  FutureOr<Map<String, double>> build() => ref.read(paneLayoutRepoProvider).load();

  /// Remembers [width] for [paneId]; `null` resets the pane to its default width.
  ///
  /// The new width is shown immediately; a failed save keeps it for this session (it's only a
  /// layout preference, so the error isn't surfaced).
  Future<void> setWidth(String paneId, double? width) async {
    final next = {...?state.value};
    if (width == null) {
      next.remove(paneId);
    } else {
      next[paneId] = width;
    }
    state = AsyncData(Map.unmodifiable(next));
    try {
      await ref.read(paneLayoutRepoProvider).saveWidth(paneId, width);
    } on Object {
      // Ignored on purpose, see above.
    }
  }

  /// Resets every pane to its default width (Settings → *Reset layout*). Unlike [setWidth], a failed
  /// save is reported (`AsyncError`), since the user explicitly asked for it.
  Future<void> resetAll() async {
    state = await AsyncValue.guard(() async {
      await ref.read(paneLayoutRepoProvider).clear();
      return const <String, double>{};
    });
  }
}

final paneLayoutProvider = AsyncNotifierProvider<PaneLayoutNotifier, Map<String, double>>(PaneLayoutNotifier.new);
