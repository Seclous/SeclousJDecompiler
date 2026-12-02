import 'package:seclous_jdecompiler/presentation/common/pickers/path_picker.dart';

/// [PathPicker] that returns queued answers instead of showing native dialogs.
final class FakePathPicker implements PathPicker {
  /// Answers for [pickDirectory], in order; `null` = cancelled. Empty queue = cancelled.
  final List<String?> directories;

  /// Answers for [pickFiles], in order. Empty queue = cancelled.
  final List<List<String>> files;

  FakePathPicker({List<String?>? directories, List<List<String>>? files})
    : directories = directories ?? [],
      files = files ?? [];

  @override
  Future<String?> pickDirectory() async => directories.isEmpty ? null : directories.removeAt(0);

  @override
  Future<List<String>> pickFiles() async => files.isEmpty ? const [] : files.removeAt(0);
}
