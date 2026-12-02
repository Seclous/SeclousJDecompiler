import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';

/// Path rules for workspaces (arc42 §8.5).
abstract final class WorkspacePaths {
  /// Throws [WorkspaceOverlapsInput] if [workspace] equals, lies inside or contains one of [inputs]
  /// (the scan would otherwise read its own output).
  ///
  /// [context] defaults to the current platform (case-insensitive on Windows) and only exists for tests.
  static void checkNoOverlap(String workspace, Iterable<String> inputs, [p.Context? context]) {
    final ctx = context ?? p.context;
    final ws = ctx.normalize(ctx.absolute(workspace));
    for (final input in inputs) {
      final normalized = ctx.normalize(ctx.absolute(input));
      if (ctx.equals(ws, normalized) || ctx.isWithin(normalized, ws) || ctx.isWithin(ws, normalized)) {
        throw WorkspaceOverlapsInput(workspacePath: ws, inputPath: normalized);
      }
    }
  }

  /// Default workspace name: the directory name.
  static String defaultName(String directory, [p.Context? context]) {
    final ctx = context ?? p.context;
    return ctx.basename(ctx.normalize(ctx.absolute(directory)));
  }
}
