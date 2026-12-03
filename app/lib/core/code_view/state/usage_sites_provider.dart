import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/code_view/domain/source_links.dart';
import 'package:seclous_jdecompiler/core/decompilation/state/decompilation_provider.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/class_info_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/state/inspection_provider.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';
import 'package:seclous_jdecompiler/core/xref/state/xref_provider.dart';

/// A class entry of an archive and a target it uses.
typedef UsageSitesKey = ({String sha256, String entryName, XrefTarget target});

/// ViewModel of the individual uses of a target in one class (*Usages* rows, F6.2): found in the class's
/// decompiled source (decompiled on demand, cached) exactly like the *Source* tab finds them ([SourceLinks]).
/// Empty when the class is not in the archive or could only be decompiled to a placeholder.
final class UsageSitesNotifier extends AsyncNotifier<List<UsageSite>> {
  final UsageSitesKey key;

  UsageSitesNotifier(this.key);

  @override
  FutureOr<List<UsageSite>> build() async {
    final content = await ref.watch(archiveContentProvider(key.sha256).future);
    final entry = content.entries.where((e) => e.name == key.entryName).firstOrNull;
    if (entry == null) return const [];
    final source = await ref.watch(decompiledSourceProvider((sha256: key.sha256, entry: entry)).future);
    final text = source.source;
    if (text == null) return const [];
    // A nested class is shown (and its uses found) in its top-level class's source.
    final top = source.entryName == entry.name
        ? entry
        : content.entries.where((e) => e.name == source.entryName).firstOrNull;
    ClassInfoEntity? info;
    if (top != null) {
      try {
        info = await ref.watch(classInfoProvider((sha256: key.sha256, entry: top)).future);
      } on Object {
        info = null; // without declarations, uses are still found (a declaration could then count as one)
      }
    }
    final linkKey = (sha256: key.sha256, entryName: source.entryName);
    final types = await ref.watch(sourceLinkTargetsProvider(linkKey).future);
    final members = await ref.watch(sourceMemberTargetsProvider(linkKey).future);
    return SourceLinks.resolve(
      text: text,
      sha256: key.sha256,
      topLevelClass: source.entryName.replaceAll(RegExp(r'\.class$'), ''),
      typeTargets: types,
      classInfo: info,
      memberTargets: members,
    ).sitesOf(key.target);
  }
}

final usageSitesProvider = AsyncNotifierProvider.autoDispose.family<UsageSitesNotifier, List<UsageSite>, UsageSitesKey>(
  UsageSitesNotifier.new,
);
