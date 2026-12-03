import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../../helpers/class_file_builder.dart';
import '../../helpers/zip_builder.dart';

/// Inputs for the cross-reference index:
///
/// * `app.ear` → `web.war` (`WEB-INF/classes/com/acme/web/Controller.class`) → `WEB-INF/lib/util.jar`
///   (`Strings`, a corrupt class) and `WEB-INF/lib/core.jar` (`Repo`, `Entity`, a multi-release copy).
/// * `copy-of-core.jar`: the same core jar on disk (indexed once).
/// * `plugin.jar`: `Plugin` uses `Repo` (a second user of core.jar).
///
/// `Controller` references `Repo.load(Key)`, `Entity`, `Strings.trim`, `java/lang/String` (JDK) and
/// `javax/servlet/Servlet` + `com/missing/Gone` (unresolved).
final class XrefFixtures {
  final String root;

  XrefFixtures(this.root);

  String get inputDir => p.join(root, 'inputs');
  String get ear => p.join(inputDir, 'app.ear');
  String get plugin => p.join(inputDir, 'plugin.jar');

  static const controller = 'WEB-INF/classes/com/acme/web/Controller.class';

  late final Uint8List coreJar = buildZip([
    ZipTestEntry.dir('com/acme/core/'),
    ZipTestEntry(
      'com/acme/core/Repo.class',
      buildClassFile(
        name: 'com/acme/core/Repo',
        methods: const [TestMember(0x0001, 'load', '(Lcom/acme/core/Key;)Lcom/acme/core/Entity;')],
      ),
    ),
    ZipTestEntry('com/acme/core/Entity.class', buildClassFile(name: 'com/acme/core/Entity')),
    ZipTestEntry('com/acme/core/Key.class', buildClassFile(name: 'com/acme/core/Key')),
    ZipTestEntry(
      'META-INF/versions/11/com/acme/core/Repo.class',
      buildClassFile(name: 'com/acme/core/Repo', superName: 'com/acme/mr/OnlyInVersions'),
    ),
    ZipTestEntry('module-info.class', buildClassFile(name: 'module-info', superName: null, access: 0x8000)),
  ]);

  late final Uint8List utilJar = buildZip([
    ZipTestEntry(
      'com/acme/util/Strings.class',
      buildClassFile(
        name: 'com/acme/util/Strings',
        methods: const [TestMember(0x0009, 'trim', '(Ljava/lang/String;)Ljava/lang/String;')],
      ),
    ),
    ZipTestEntry('com/acme/util/Broken.class', [0xCA, 0xFE, 0xBA, 0xBE, 0, 0, 0, 61, 0]),
  ]);

  late final Uint8List war = buildZip([
    ZipTestEntry(
      controller,
      buildClassFile(
        name: 'com/acme/web/Controller',
        superName: 'javax/servlet/Servlet',
        fields: const [TestMember(0x0002, 'repo', 'Lcom/acme/core/Repo;')],
        refs: const [
          TestRef(TestRefKind.method, 'com/acme/core/Repo', 'load', '(Lcom/acme/core/Key;)Lcom/acme/core/Entity;'),
          TestRef(TestRefKind.method, 'com/acme/util/Strings', 'trim', '(Ljava/lang/String;)Ljava/lang/String;'),
          TestRef(TestRefKind.field, 'com/missing/Gone', 'X', 'I'),
        ],
      ),
    ),
    ZipTestEntry('WEB-INF/lib/util.jar', utilJar),
    ZipTestEntry('WEB-INF/lib/core.jar', coreJar),
  ]);

  late final Uint8List earBytes = buildZip([ZipTestEntry('web.war', war)]);

  late final Uint8List pluginJar = buildZip([
    ZipTestEntry(
      'com/acme/plugin/Plugin.class',
      buildClassFile(
        name: 'com/acme/plugin/Plugin',
        refs: const [TestRef(TestRefKind.method, 'com/acme/core/Repo', 'other', '()V')],
      ),
    ),
  ]);

  Future<void> create() async {
    await Directory(inputDir).create(recursive: true);
    await File(ear).writeAsBytes(earBytes);
    await File(p.join(inputDir, 'copy-of-core.jar')).writeAsBytes(coreJar);
    await File(plugin).writeAsBytes(pluginJar);
  }
}
