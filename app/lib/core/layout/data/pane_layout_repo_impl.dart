import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/common/errors/guard_exceptions.dart';
import 'package:seclous_jdecompiler/core/layout/domain/pane_layout_repo.dart';
import 'package:seclous_jdecompiler/services/storage/key_value_store_service.dart';

final class PaneLayoutRepoImpl implements PaneLayoutRepo {
  /// JSON object `{paneId: width}`.
  static const widthsKey = 'layout.paneWidths';

  final KeyValueStoreService _store;
  const PaneLayoutRepoImpl(this._store);

  @override
  Future<Map<String, double>> load() => guardExceptions(() async => _read());

  @override
  Future<void> saveWidth(String paneId, double? width) => guardExceptions(() async {
    final widths = _read();
    if (width == null) {
      widths.remove(paneId);
    } else {
      widths[paneId] = width;
    }
    if (widths.isEmpty) {
      await _store.remove(widthsKey);
    } else {
      await _store.setString(widthsKey, jsonEncode(widths));
    }
  });

  @override
  Future<void> clear() => guardExceptions(() => _store.remove(widthsKey));

  /// Malformed data is ignored instead of failing (it's only a layout preference).
  Map<String, double> _read() {
    final raw = _store.getString(widthsKey);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return {};
      return {
        for (final MapEntry(:key, :value) in decoded.entries)
          if (value is num && value.isFinite && value > 0) key: value.toDouble(),
      };
    } on FormatException {
      return {};
    }
  }
}

final paneLayoutRepoProvider = Provider<PaneLayoutRepo>((Ref ref) {
  final store = ref.watch(keyValueStoreServiceProvider);
  return PaneLayoutRepoImpl(store);
});
