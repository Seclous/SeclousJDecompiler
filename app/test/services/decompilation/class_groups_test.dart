import 'package:flutter_test/flutter_test.dart';
import 'package:seclous_jdecompiler/services/decompilation/class_groups.dart';

void main() {
  test('internal names strip .class, layout folders and multi-release prefixes', () {
    expect(ClassGroups.internalName('com/acme/Foo.class'), 'com/acme/Foo');
    expect(ClassGroups.internalName('BOOT-INF/classes/com/acme/Foo.class'), 'com/acme/Foo');
    expect(ClassGroups.internalName('WEB-INF/classes/Web.class'), 'Web');
    expect(ClassGroups.internalName(r'META-INF/versions/21/com/acme/Foo$1.class'), r'com/acme/Foo$1');
  });

  test('class entries', () {
    expect(ClassGroups.isClassEntry('a/B.class'), isTrue);
    expect(ClassGroups.isClassEntry('a/B.txt'), isFalse);
    expect(ClassGroups.isClassEntry('weird.class/'), isFalse);
  });

  test('nested classes belong to the shortest existing top-level class', () {
    final entries = {
      'a/Foo.class',
      r'a/Foo$Bar.class',
      r'a/Foo$Bar$1.class',
      r'a/Lonely$Inner.class',
      r'b/$Dollar.class',
    };
    expect(ClassGroups.topLevelOf(r'a/Foo$Bar$1.class', entries), 'a/Foo.class');
    expect(ClassGroups.topLevelOf('a/Foo.class', entries), 'a/Foo.class');
    // No outer class in the archive: decompiled on its own.
    expect(ClassGroups.topLevelOf(r'a/Lonely$Inner.class', entries), r'a/Lonely$Inner.class');
    // A leading `$` is part of the name.
    expect(ClassGroups.topLevelOf(r'b/$Dollar.class', entries), r'b/$Dollar.class');
  });

  test('groups put the top-level class first', () {
    final groups = ClassGroups.group([r'a/Foo$1.class', 'a/Foo.class', 'a/Bar.class', r'a/Foo$Baz.class']);
    expect(groups, {
      'a/Foo.class': ['a/Foo.class', r'a/Foo$1.class', r'a/Foo$Baz.class'],
      'a/Bar.class': ['a/Bar.class'],
    });
  });
}
