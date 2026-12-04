import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/decompilation/state/decompilation_provider.dart';
import 'package:seclous_jdecompiler/core/findings/data/findings_repo_impl.dart';
import 'package:seclous_jdecompiler/core/findings/domain/finding_item_entity.dart';
import 'package:seclous_jdecompiler/core/findings/domain/findings_repo.dart';
import 'package:seclous_jdecompiler/core/scan/state/scan_provider.dart';
import 'package:seclous_jdecompiler/core/workspace/state/workspace_provider.dart';

/// ViewModel of all findings of the open workspace (Findings tab); `null` while none is open.
///
/// Every job that stores findings reloads the scan summary (its finding counts), so a new summary reloads the
/// list too; so does a new decompilation summary (lazy decompiles).
final class FindingsNotifier extends AsyncNotifier<List<FindingItemEntity>?> {
  @override
  FutureOr<List<FindingItemEntity>?> build() {
    final path = ref.watch(workspaceProvider.select((s) => s.value?.path));
    ref
      ..watch(scanSummaryProvider.select((s) => s.value))
      // Opening a class decompiles it (and may store a finding) without reloading the scan summary.
      ..watch(decompilationSummaryProvider.select((s) => s.value));
    if (path == null) return null;
    return LoadFindingsUseCase(ref.read(findingsRepoProvider)).call();
  }
}

final findingsProvider = AsyncNotifierProvider<FindingsNotifier, List<FindingItemEntity>?>(FindingsNotifier.new);
