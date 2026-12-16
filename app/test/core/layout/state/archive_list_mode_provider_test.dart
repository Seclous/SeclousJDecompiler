import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/layout/domain/archive_list_mode.dart';
import 'package:seclous_jdecompiler/core/layout/state/archive_list_mode_provider.dart';

void main() {
  test('starts nested and keeps the selected mode', () {
    final container = ProviderContainer.test();
    expect(container.read(archiveListModeProvider), ArchiveListMode.nested);
    container.read(archiveListModeProvider.notifier).select(ArchiveListMode.flat);
    expect(container.read(archiveListModeProvider), ArchiveListMode.flat);
  });
}
