import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/core/layout/domain/archive_list_mode.dart';

/// ViewModel of the archives list mode (nested / flat). Kept for the session only and not part of the navigation
/// history: back / forward never switches it.
final class ArchiveListModeNotifier extends Notifier<ArchiveListMode> {
  @override
  ArchiveListMode build() => ArchiveListMode.nested;

  void select(ArchiveListMode mode) => state = mode;
}

final archiveListModeProvider = NotifierProvider<ArchiveListModeNotifier, ArchiveListMode>(ArchiveListModeNotifier.new);
