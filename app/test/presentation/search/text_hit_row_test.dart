import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_entities.dart';
import 'package:seclous_jdecompiler/core/search/domain/text_matcher.dart';
import 'package:seclous_jdecompiler/presentation/search/search_everywhere_dialog.dart';
import 'package:seclous_jdecompiler/presentation/search/search_target.dart';

void main() {
  test('the excerpt drops leading blanks and keeps the first match of a long line in view', () {
    final (short, shortRanges) = TextHitRow.excerpt('    foo(bar);', [(8, 11)]);
    expect(short, 'foo(bar);');
    expect(shortRanges, [(4, 7)]);
    final long = '${'x' * 100}needle';
    final (text, ranges) = TextHitRow.excerpt(long, [(100, 106)]);
    expect(text, '…${'x' * 32}needle');
    expect(text.substring(ranges.single.$1, ranges.single.$2), 'needle');
  });

  TextHitLine hit(String entry, SearchedTextKind kind) => TextHitLine(
    TextFileHitEntity(archiveSha256: 'sha', archivePath: 'app.jar', entryName: entry, kind: kind, lines: const []),
    const TextLineMatch(line: 7, text: 'x', offset: 0, ranges: [(0, 1)]),
  );

  test('a decompiled class is shown as its .java file; a constants hit opens without a line', () {
    expect(hit('a/Foo.class', SearchedTextKind.source).fileName, 'Foo.java');
    expect(hit('a/Foo.class', SearchedTextKind.constants).fileName, 'Foo.class');
    const query = TextQuery('x');
    final source = textSearchTargetOf(hit('a/Foo.class', SearchedTextKind.source), query) as OpenFileTarget;
    expect(source.find!.line, 7);
    expect(source.find!.query, query);
    final constants = textSearchTargetOf(hit('a/Foo.class', SearchedTextKind.constants), query) as OpenFileTarget;
    expect(constants.find!.line, isNull);
  });
}
