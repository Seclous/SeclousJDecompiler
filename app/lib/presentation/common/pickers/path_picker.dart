import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Native file/folder dialogs.
///
/// Like `showDialog`, these are a UI concern, so they live in the presentation layer. The provider
/// lets widget tests replace the platform dialogs.
abstract interface class PathPicker {
  /// A single folder, or `null` if the dialog was cancelled.
  Future<String?> pickDirectory();

  /// Any number of files; empty if the dialog was cancelled.
  Future<List<String>> pickFiles();
}

final class FileSelectorPathPicker implements PathPicker {
  const FileSelectorPathPicker();

  @override
  Future<String?> pickDirectory() => getDirectoryPath();

  @override
  Future<List<String>> pickFiles() async => [for (final file in await openFiles()) file.path];
}

final pathPickerProvider = Provider<PathPicker>((Ref ref) => const FileSelectorPathPicker());
