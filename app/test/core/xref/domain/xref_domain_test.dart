import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/xref/domain/class_usage_entity.dart';
import 'package:seclous_jdecompiler/core/xref/domain/dependency_graph.dart';
import 'package:seclous_jdecompiler/core/xref/domain/xref_summary_entity.dart';

void main() {
  ArchiveNodeEntity node(String sha, {String kind = 'jar'}) =>
      ArchiveNodeEntity(sha256: sha, path: '/in/app.ear!/lib/$sha.$kind', kind: kind, classCount: 1);
  DependencyEdgeEntity edge(String from, String to, int refs) =>
      DependencyEdgeEntity(fromSha256: from, toSha256: to, refCount: refs, classCount: 1);

  // a → b → c → jdk, d → b, b → jdk
  final graph = DependencyGraph(
    nodes: [
      node('a'),
      node('b'),
      node('c'),
      node('d'),
      node('jdk', kind: 'jmod'),
    ],
    edges: [edge('a', 'b', 5), edge('b', 'c', 3), edge('c', 'jdk', 9), edge('d', 'b', 7), edge('b', 'jdk', 2)],
  );

  group('ArchiveNodeEntity', () {
    test('name is the innermost file name', () {
      expect(node('core').name, 'core.jar');
      expect(const ArchiveNodeEntity(sha256: 'x', path: r'C:\in\x.jar', kind: 'jar', classCount: 0).name, 'x.jar');
    });
  });

  group('DependencyGraph', () {
    test('looks up nodes and edges', () {
      expect(graph.isEmpty, isFalse);
      expect(graph.node('b')!.name, 'b.jar');
      expect(graph.node('zzz'), isNull);
      expect(graph.edge('a', 'b')!.refCount, 5);
      expect(graph.edge('b', 'a'), isNull);
      expect(DependencyGraph(nodes: const [], edges: const []).isEmpty, isTrue);
    });

    test('direct neighbourhood, most referenced first', () {
      final around = graph.neighbourhood('b')!;
      expect(around.focus.sha256, 'b');
      expect(around.dependsOn.map((l) => (l.node.sha256, l.refCount)), [('c', 3), ('jdk', 2)]);
      expect(around.usedBy.map((l) => l.node.sha256), ['d', 'a']);
      expect(graph.neighbourhood('nope'), isNull);
    });
  });

  group('entities', () {
    test('summary counts and equality', () {
      const pending = XrefSummaryEntity(uniqueArchiveCount: 3, indexedArchiveCount: 1);
      expect((pending.pendingArchiveCount, pending.hasPending, pending.isIndexed), (2, true, true));
      expect(const XrefSummaryEntity().isIndexed, isFalse);
      expect(pending, const XrefSummaryEntity(uniqueArchiveCount: 3, indexedArchiveCount: 1));
      expect(pending.hashCode, const XrefSummaryEntity(uniqueArchiveCount: 3, indexedArchiveCount: 1).hashCode);
      expect(pending == const XrefSummaryEntity(uniqueArchiveCount: 3), isFalse);
    });

    test('progress fraction', () {
      expect(const XrefProgressEntity(archivesDone: 1, archivesTotal: 4, classesIndexed: 0).fraction, 0.25);
      expect(const XrefProgressEntity(archivesDone: 0, archivesTotal: 0, classesIndexed: 0).fraction, 1);
    });

    test('targets compare by value', () {
      const a = XrefTarget.ofMember('a/B', kind: XrefMemberKind.method, name: 'run', descriptor: '()V');
      const b = XrefTarget.ofMember('a/B', kind: XrefMemberKind.method, name: 'run', descriptor: '()V');
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.isMember, isTrue);
      expect(const XrefTarget.ofClass('a/B').isMember, isFalse);
      expect(a == const XrefTarget.ofClass('a/B'), isFalse);
    });

    test('names are shown in Java notation', () {
      const usage = ClassUsageEntity(archiveSha256: 's', archivePath: 'p', entryName: 'e', className: 'a/b/C');
      const dependency = ClassDependencyEntity(
        className: r'a/b/C$D',
        refCount: 1,
        resolution: ClassResolution.unresolved,
      );
      const unresolved = UnresolvedClassEntity(className: 'c/Z', refCount: 1, archiveCount: 1);
      expect(usage.name, 'a.b.C');
      expect(dependency.name, startsWith('a.b.C'));
      expect(unresolved.name, 'c.Z');
    });
  });
}
