import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/workspace/domain/workspace_paths.dart';

void main() {
  final posix = p.Context(style: p.Style.posix, current: '/home/me');
  final windows = p.Context(style: p.Style.windows, current: r'C:\Users\me');

  group('checkNoOverlap', () {
    test('accepts unrelated paths (incl. a shared name prefix)', () {
      WorkspacePaths.checkNoOverlap('/ws/acme', ['/data/in', '/data/app.jar', '/ws/acme-old'], posix);
      WorkspacePaths.checkNoOverlap(r'D:\ws\acme', [r'D:\data\in', r'D:\ws\acmex'], windows);
    });

    test('rejects a workspace inside an input directory', () {
      expect(
        () => WorkspacePaths.checkNoOverlap('/data/in/ws', ['/data/in'], posix),
        throwsA(
          isA<WorkspaceOverlapsInput>()
              .having((e) => e.workspacePath, 'workspace', '/data/in/ws')
              .having((e) => e.inputPath, 'input', '/data/in'),
        ),
      );
    });

    test('rejects an input inside the workspace', () {
      expect(
        () => WorkspacePaths.checkNoOverlap('/ws', ['/ws/extracted/a.jar'], posix),
        throwsA(isA<WorkspaceOverlapsInput>()),
      );
    });

    test('rejects the workspace itself, also via relative / unnormalized paths', () {
      expect(
        () => WorkspacePaths.checkNoOverlap('ws', ['/home/me/x/../ws/'], posix),
        throwsA(isA<WorkspaceOverlapsInput>()),
      );
    });

    test('compares case-insensitively on Windows', () {
      expect(
        () => WorkspacePaths.checkNoOverlap(r'd:\DATA\in\ws', [r'D:\data\IN'], windows),
        throwsA(isA<WorkspaceOverlapsInput>()),
      );
    });
  });

  test('defaultName is the directory name', () {
    expect(WorkspacePaths.defaultName('/ws/acme-prod/', posix), 'acme-prod');
    expect(WorkspacePaths.defaultName(r'D:\Analysis\acme', windows), 'acme');
  });
}
