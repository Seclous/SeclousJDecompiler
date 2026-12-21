import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/xref/domain/connection.dart';

void main() {
  group('ConnectionPaths.find', () {
    // 1 → 2 → 3 → 4, 1 → 5 → 4, 3 → 6 → 2 (cycle), 7 → 4 (not reachable from 1).
    final edges = {
      1: {2, 5},
      2: {3},
      3: {4, 6},
      5: {4},
      6: {2},
      7: {4},
    };

    test('lists every simple path up to maxHops, shortest first', () {
      final result = ConnectionPaths.find(from: 1, to: 4, edges: edges, maxHops: 6);
      expect(result.paths, [
        [1, 5, 4],
        [1, 2, 3, 4],
      ]);
      expect(result.truncated, isFalse);
    });

    test('maxHops cuts longer paths', () {
      expect(ConnectionPaths.find(from: 1, to: 4, edges: edges, maxHops: 2).paths, [
        [1, 5, 4],
      ]);
      expect(ConnectionPaths.find(from: 1, to: 4, edges: edges, maxHops: 1).paths, isEmpty);
    });

    test('only the direction from start to target', () {
      expect(ConnectionPaths.find(from: 4, to: 1, edges: edges, maxHops: 12).paths, isEmpty);
    });

    test('same node has no path', () {
      expect(ConnectionPaths.find(from: 1, to: 1, edges: edges, maxHops: 6).paths, isEmpty);
    });

    test('limit truncates and says so', () {
      // A ladder with many paths: 0 → {1, 2} → {3, 4} → {5, 6} → 7.
      final ladder = {
        0: {1, 2},
        1: {3, 4},
        2: {3, 4},
        3: {5, 6},
        4: {5, 6},
        5: {7},
        6: {7},
      };
      final all = ConnectionPaths.find(from: 0, to: 7, edges: ladder, maxHops: 4);
      expect(all.paths, hasLength(8));
      expect(all.truncated, isFalse);
      final limited = ConnectionPaths.find(from: 0, to: 7, edges: ladder, maxHops: 4, limit: 3);
      expect(limited.paths, hasLength(3));
      expect(limited.truncated, isTrue);
      expect(limited.paths.first, [0, 1, 3, 5, 7]);
      final exact = ConnectionPaths.find(from: 0, to: 7, edges: ladder, maxHops: 4, limit: 8);
      expect(exact.truncated, isFalse);
    });

    test('budget stops the listing', () {
      final result = ConnectionPaths.find(from: 1, to: 4, edges: edges, maxHops: 6, budget: 2);
      expect(result.truncated, isTrue);
    });

    test('a path never passes through the target', () {
      // 1 → 2 → 3, 2 → 3 → 4 → … : 3 is the target; 3 → 2 must not lead to longer paths ending at 3 again.
      final g = {
        1: {2},
        2: {3},
        3: {2},
      };
      expect(ConnectionPaths.find(from: 1, to: 3, edges: g, maxHops: 6).paths, [
        [1, 2, 3],
      ]);
    });
  });

  group('entities', () {
    test('class ref equality ignores the display path, simple name is dotted', () {
      const a = ConnectionClassRef(sha256: 's', archivePath: '/a.jar', entryName: r'com/acme/Outer$Inner.class');
      const b = ConnectionClassRef(sha256: 's', archivePath: '/other', entryName: r'com/acme/Outer$Inner.class');
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.simpleName, 'Outer.Inner');
      expect(const ConnectionQuery(from: a, to: b), const ConnectionQuery(from: a, to: b));
      expect(const ConnectionQuery(from: a, to: b, maxHops: 3), isNot(const ConnectionQuery(from: a, to: b)));
    });

    test('class entity names and result helpers', () {
      const c = ConnectionClassEntity(sha256: 's', archivePath: '/a', entryName: 'a/b/C.class', className: 'a/b/C');
      expect((c.simpleName, c.packageName), ('C', 'a.b'));
      const d = ConnectionClassEntity(sha256: 's', archivePath: '/a', entryName: 'C.class', className: 'C');
      expect(d.packageName, '');
      expect(const ConnectionResultEntity.problem(ConnectionProblem.sameClass).shortestHops, isNull);
      expect(
        const ConnectionResultEntity(
          classes: [c, d],
          paths: [
            [0, 1],
          ],
        ).shortestHops,
        1,
      );
    });
  });

  group('red flags (F12.8)', () {
    const a = ConnectionClassEntity(
      sha256: 'web',
      archivePath: '/web.war',
      entryName: 'com/w/A.class',
      className: 'com/w/A',
    );
    const b = ConnectionClassEntity(
      sha256: 'core',
      archivePath: '/core.jar',
      entryName: 'com/c/B.class',
      className: 'com/c/B',
    );
    const c = ConnectionClassEntity(
      sha256: 'core',
      archivePath: '/core.jar',
      entryName: 'com/c/C.class',
      className: 'com/c/C',
    );
    const result = ConnectionResultEntity(
      classes: [a, b, c],
      paths: [
        [0, 2],
        [0, 1, 2],
      ],
    );
    ConnectionClassRef flagOf(ConnectionClassEntity e, {String? entry}) =>
        ConnectionClassRef(sha256: e.sha256, archivePath: e.archivePath, entryName: entry ?? e.entryName);

    test('a flag covers its class and, through a nested class, its outer class; not other archives', () {
      expect(ConnectionFlags.covers(flagOf(b), b), isTrue);
      expect(ConnectionFlags.covers(flagOf(b, entry: b.entryName.replaceAll('.class', r'$Inner.class')), b), isTrue);
      expect(ConnectionFlags.covers(flagOf(b, entry: b.entryName.replaceAll('.class', 'Other.class')), b), isFalse);
      expect(
        ConnectionFlags.covers(ConnectionClassRef(sha256: 'other', archivePath: '/x', entryName: b.entryName), b),
        isFalse,
      );
    });

    test('chains through a flagged class are invalid and can be dropped', () {
      final flagged = ConnectionFlags.flaggedIn(result, [flagOf(b)]);
      expect(flagged, {1});
      expect([for (final p in result.paths) ConnectionFlags.isInvalid(p, flagged)], [false, true]);
      final shown = ConnectionFlags.withoutInvalid(result, flagged);
      expect(shown.paths, [
        [0, 2],
      ]);
      expect(shown.classes, result.classes);
      expect(identical(ConnectionFlags.withoutInvalid(result, const {}), result), isTrue);
      expect(ConnectionFlags.flaggedIn(result, const []), isEmpty);
    });

    test('toggle adds at the end or removes', () {
      final once = ConnectionFlags.toggle([flagOf(a)], flagOf(b));
      expect(once, [flagOf(a), flagOf(b)]);
      expect(ConnectionFlags.toggle(once, flagOf(a)), [flagOf(b)]);
    });
  });

  group('connection types', () {
    const a = ConnectionClassRef(sha256: 's', archivePath: '/a.jar', entryName: 'A.class');
    const d = ConnectionClassRef(sha256: 's', archivePath: '/a.jar', entryName: 'D.class');

    test('defaults are every type; explicit and implicit split the types', () {
      expect(ConnectionType.defaults, ConnectionType.values.toSet());
      expect({...ConnectionType.explicit, ...ConnectionType.implicit}, ConnectionType.values.toSet());
      expect(ConnectionType.explicit.any((t) => t.isImplicit), isFalse);
      expect(ConnectionType.implicit.every((t) => t.isImplicit), isTrue);
    });

    test('queries are equal by their types regardless of order', () {
      const q1 = ConnectionQuery(from: a, to: d, types: {ConnectionType.field, ConnectionType.method});
      const q2 = ConnectionQuery(from: a, to: d, types: {ConnectionType.method, ConnectionType.field});
      expect(q1, q2);
      expect(q1.hashCode, q2.hashCode);
      expect(q1, isNot(const ConnectionQuery(from: a, to: d)));
      expect(const ConnectionQuery(from: a, to: d, types: {ConnectionType.field}), isNot(q1));
    });

    test('typesOf of a result; class entities are equal by archive and entry', () {
      const c = ConnectionClassEntity(sha256: 's', archivePath: '/a.jar', entryName: 'A.class', className: 'A');
      const result = ConnectionResultEntity(
        classes: [c, c],
        paths: [
          [0, 1],
        ],
        links: {
          (0, 1): {ConnectionType.generic},
        },
      );
      expect(result.typesOf(0, 1), {ConnectionType.generic});
      expect(result.typesOf(1, 0), isEmpty);
      expect(c, const ConnectionClassEntity(sha256: 's', archivePath: '/other', entryName: 'A.class', className: 'A'));
      expect(const ConnectionResultEntity.problem(ConnectionProblem.sameClass).skippedDispatch, isEmpty);
    });
  });
}
