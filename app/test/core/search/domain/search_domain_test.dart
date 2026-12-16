import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/core/search/domain/file_mask.dart';
import 'package:seclous_jdecompiler/core/search/domain/name_matcher.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_entities.dart';
import 'package:seclous_jdecompiler/core/search/domain/search_usecases.dart';
import 'package:seclous_jdecompiler/core/search/domain/text_matcher.dart';

void main() {
  group('NameMatcher', () {
    test('ranks exact, prefix, camel humps, word start, substring', () {
      expect(NameMatcher('StringUtils').match('StringUtils')!.score, 1010);
      expect(NameMatcher('stringutils').match('StringUtils')!.score, 1000);
      expect(NameMatcher('String').match('StringUtils')!.score, 810);
      expect(NameMatcher('string').match('StringUtils')!.score, 800);
      final camel = NameMatcher('StrUt').match('StringUtils')!;
      expect(camel.score, 600);
      expect(camel.ranges, [(0, 3), (6, 8)]);
      expect(NameMatcher('Utils').match('StringUtils')!.score, 500);
      expect(NameMatcher('NuPoEx').match('MyNullPointerException')!.score, 400);
      expect(NameMatcher('ingut').match('StringUtils')!.score, 300);
      expect(NameMatcher('xyz').match('StringUtils'), isNull);
      expect(NameMatcher('NPE').match('NullPointerException')!.score, 600);
    });

    test('wildcards match segments in order', () {
      final anchored = NameMatcher('Str*ils').match('StringUtils')!;
      expect(anchored.score, 300);
      expect(anchored.ranges, [(0, 3), (8, 11)]);
      expect(NameMatcher('*Utils').match('StringUtils')!.score, 200);
      expect(NameMatcher('ils*Str').match('StringUtils'), isNull);
      expect(NameMatcher('*').isEmpty, isTrue);
      expect(NameMatcher('*').match('x')!.score, 0);
    });

    test('humps, fragments, prefix and word starts', () {
      expect(NameMatcher.humps('XMLParser2x'), ['X', 'M', 'L', 'Parser', '2x']);
      expect(NameMatcher.humps('a.b_c'), ['a', '.b', '_c']);
      expect(NameMatcher('StrUt').fragments, ['str', 'ut']);
      expect(NameMatcher('StrUt').prefix, 'Str');
      expect(NameMatcher('*Ut').prefix, '');
      expect(NameMatcher.isWordStart('XMLParser', 3), isTrue);
      expect(NameMatcher.isWordStart('XMLParser', 1), isFalse);
      expect(NameMatcher.isWordStart('a.b', 2), isTrue);
      expect(NameMatcher.isWordStart('ab12', 2), isTrue);
      expect(NameMatcher.isWordStart('ab', 1), isFalse);
    });
  });

  group('TextMatcher', () {
    test('literal, case, whole words and wildcard', () {
      final plain = TextMatcher.compile(const TextQuery('hello'));
      expect(plain.fragments, ['hello']);
      expect(plain.matchRanges('Hello hello'), [(0, 5), (6, 11)]);
      final cased = TextMatcher.compile(const TextQuery('hello', matchCase: true));
      expect(cased.matchRanges('Hello hello'), [(6, 11)]);
      final words = TextMatcher.compile(const TextQuery('id', wholeWords: true));
      expect(words.matchRanges('id idx x.id'), [(0, 2), (9, 11)]);
      final wildcard = TextMatcher.compile(const TextQuery('jdbc:*//'));
      expect(wildcard.fragments, ['jdbc:', '//']);
      expect(wildcard.matchRanges('url=jdbc:mysql://db'), [(4, 17)]);
    });

    test('matches line by line with numbers and offsets', () {
      final matcher = TextMatcher.compile(const TextQuery('a'));
      final lines = matcher.matchLines('xa\r\nbb\naa');
      expect([for (final l in lines) l.line], [1, 3]);
      expect(lines.first.text, 'xa');
      expect(lines.last.offset, 7);
      expect(lines.last.ranges, [(0, 1), (1, 2)]);
      expect(matcher.matchLines('a\na\na', limit: 2), hasLength(2));
    });

    test('regular expressions and their literals', () {
      final regex = TextMatcher.compile(const TextQuery(r'get\w+Name', regex: true));
      expect(regex.fragments, ['get', 'name']);
      expect(regex.matchRanges('getUserName()'), [(0, 11)]);
      expect(() => TextMatcher.compile(const TextQuery('(', regex: true)), throwsFormatException);
      expect(() => TextMatcher.compile(const TextQuery('')), throwsFormatException);
      expect(() => TextMatcher.compile(const TextQuery('**')), throwsFormatException);
      expect(TextMatcher.regexLiterals('a|b'), isEmpty);
      expect(TextMatcher.regexLiterals('abc?d'), ['ab', 'd']);
      expect(TextMatcher.regexLiterals(r'foo(bar)+baz\.x'), ['foo', 'baz.x']);
      expect(TextMatcher.regexLiterals('ab[cd]ef{2}g'), ['ab', 'e', 'g']);
      expect(TextMatcher.regexLiterals(r'^x+y$'), ['x', 'y']);
      expect(TextMatcher.regexLiterals('a\\'), ['a']);
    });

    test('query equality', () {
      const query = TextQuery('x');
      expect(query.copyWith(regex: true), const TextQuery('x', regex: true));
      expect(query.copyWith().hashCode, query.hashCode);
      expect(query == const TextQuery('y'), isFalse);
    });
  });

  group('FileMask', () {
    test('includes, excludes, paths and class files as java', () {
      expect(FileMask.parse('').isEmpty, isTrue);
      expect(FileMask.parse(' , ! ').matches('a/b.txt'), isTrue);
      final mask = FileMask.parse('*.java, *.XML, !*Test*');
      expect(mask.matches('com/acme/Foo.class'), isTrue);
      expect(mask.matches('config/a.xml'), isTrue);
      expect(mask.matches('com/acme/FooTest.class'), isFalse);
      expect(mask.matches('readme.txt'), isFalse);
      final path = FileMask.parse('META-INF/*.properties');
      expect(path.matches('META-INF/app.properties'), isTrue);
      expect(path.matches('META-INF/sub/app.properties'), isFalse);
      expect(FileMask.parse('/META-INF/?.mf').matches('META-INF/a.mf'), isTrue);
      expect(FileMask.parse('!*.class').matches('a.txt'), isTrue);
    });
  });

  group('NameQuery', () {
    test('line suffix, members and paths', () {
      final line = NameQuery.parse(' Foo:42 ');
      expect(line.pattern, 'Foo');
      expect(line.line, 42);
      expect(line.ownerPattern, isNull);

      final member = NameQuery.parse('StringUtils.trimAll');
      expect(member.ownerPattern, 'StringUtils');
      expect(member.memberPattern, 'trimAll');
      final constant = NameQuery.parse('com.acme.StringUtils.DEF');
      expect(constant.ownerPattern, 'com.acme.StringUtils');
      expect(constant.memberPattern, 'DEF');

      final file = NameQuery.parse('settings.xml');
      expect(file.ownerPattern, isNull);
      expect(file.memberPattern, 'settings.xml');
      final path = NameQuery.parse('config/Settings.xml');
      expect(path.inPath, isTrue);
      expect(path.ownerPattern, isNull);
      expect(NameQuery.parse('*').isEmpty, isTrue);
    });

    test('tabs and scopes', () {
      expect(NameSearchTab.members.kinds, {NameHitKind.field, NameHitKind.method});
      expect(const AllScope(), const AllScope());
      expect(const AllScope().hashCode, 0);
      expect(const ArchiveScope(sha256: 'a', path: 'x'), const ArchiveScope(sha256: 'a', path: 'y'));
      expect(const ArchiveScope(sha256: 'a', path: 'x').hashCode, const ArchiveScope(sha256: 'a', path: 'y').hashCode);
      expect(
        const FileScope(sha256: 'a', archivePath: 'x', entryName: 'e'),
        const FileScope(sha256: 'a', archivePath: 'y', entryName: 'e'),
      );
      expect(
        const FileScope(sha256: 'a', archivePath: 'x', entryName: 'e').hashCode,
        const FileScope(sha256: 'a', archivePath: 'x', entryName: 'e').hashCode,
      );
      const hit = NameHitEntity(
        kind: NameHitKind.classType,
        name: 'Foo',
        ranges: [],
        detail: '',
        archiveSha256: 'a',
        archivePath: 'x',
        score: 1,
        entryName: 'Foo.CLASS',
      );
      expect(hit.isClassFile, isTrue);
    });
  });

  group('SearchHistory', () {
    test('adds to the top, moves duplicates up, trims, ignores blanks, keeps 10', () {
      expect(SearchHistory.add(const [], '  Foo '), ['Foo']);
      expect(SearchHistory.add(const ['A', 'B', 'C'], 'B'), ['B', 'A', 'C']);
      const history = ['A'];
      expect(SearchHistory.add(history, '   '), same(history));
      final full = [for (var i = 0; i < 10; i++) 'q$i'];
      expect(SearchHistory.add(full, 'new'), ['new', ...full.take(9)]);
      expect(SearchHistory.normalize(const ['a', ' ', 'a ', 'b']), ['a', 'b']);
    });
  });
}
