import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../../helpers/class_file_builder.dart';
import '../../helpers/zip_builder.dart';

/// Inputs for the search index (F7): `app.jar` with classes (string constants, members, a nested and an anonymous
/// class), text files (UTF-8 XML, ISO-8859-1 properties), a binary and a nested `lib/inner.jar`; plus `other.jar`.
final class SearchFixtures {
  final String root;

  SearchFixtures(this.root);

  String get inputDir => p.join(root, 'inputs');
  String get appJarPath => p.join(inputDir, 'app.jar');

  static const stringUtils = 'com/acme/StringUtils.class';
  static const inner = r'com/acme/StringUtils$Inner.class';
  static const anonymous = r'com/acme/StringUtils$1.class';
  static const settings = 'config/settings.xml';
  static const properties = 'META-INF/app.properties';

  late final Uint8List innerJar = buildZip([
    ZipTestEntry('org/other/Thing.class', buildClassFile(name: 'org/other/Thing', strings: const ['nested constant'])),
    ZipTestEntry('readme.txt', utf8.encode('nested secret text\nsecond line')),
  ]);

  late final Uint8List appJar = buildZip([
    ZipTestEntry.dir('com/acme/'),
    ZipTestEntry(
      stringUtils,
      buildClassFile(
        name: 'com/acme/StringUtils',
        strings: const ['Hello World', 'jdbc:mysql://db', 'multi\nline'],
        fields: const [TestMember(0x0019, 'DEFAULT_NAME', 'Ljava/lang/String;')],
        methods: const [
          TestMember(0x0009, 'trimAll', '(Ljava/lang/String;I)Ljava/lang/String;'),
          TestMember(0x1009, 'lambda\$0', '()V'), // synthetic: not indexed
        ],
      ),
    ),
    ZipTestEntry(inner, buildClassFile(name: r'com/acme/StringUtils$Inner', strings: const ['inner secret'])),
    ZipTestEntry(anonymous, buildClassFile(name: r'com/acme/StringUtils$1')),
    ZipTestEntry(
      settings,
      utf8.encode('<settings>\n  <timeout>30</timeout>\n  <url>jdbc:mysql://prod</url>\n</settings>'),
    ),
    ZipTestEntry(properties, latin1.encode('name=Grüße\ndb.url=jdbc:mysql://test')),
    ZipTestEntry('blob', [0x89, 0x50, 0x4E, 0x47, 0, 0, 0, 0x0D, ...utf8.encode('jdbc:mysql://binary')]),
    ZipTestEntry('lib/inner.jar', innerJar),
  ]);

  late final Uint8List otherJar = buildZip([
    ZipTestEntry('org/xml/XmlParser.class', buildClassFile(name: 'org/xml/XmlParser', strings: const ['Hello again'])),
  ]);

  Future<void> create() async {
    await Directory(inputDir).create(recursive: true);
    await File(appJarPath).writeAsBytes(appJar);
    await File(p.join(inputDir, 'other.jar')).writeAsBytes(otherJar);
  }
}
