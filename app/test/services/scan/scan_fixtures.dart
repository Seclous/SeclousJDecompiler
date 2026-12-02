import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../../helpers/zip_builder.dart';

/// Builds a directory of scan inputs covering F1 (nested archives, duplicates, jmod, loose classes,
/// zip slip, corrupt and encrypted archives, a file without archive extension).
final class ScanFixtures {
  final String root;

  ScanFixtures(this.root);

  String get inputDir => p.join(root, 'inputs');
  String get ear => p.join(inputDir, 'app.ear');
  String get extraJar => p.join(root, 'extra', 'core-copy.jar');

  late final Uint8List coreJar = buildZip([
    ZipTestEntry.dir('com/acme/'),
    ZipTestEntry('com/acme/A.class', classBytes(61)),
    ZipTestEntry('com/acme/B.class', classBytes(65)),
    ZipTestEntry('META-INF/versions/21/com/acme/A.class', classBytes(65)),
    ZipTestEntry('README.txt', List.filled(100, 0x41)),
  ]);

  late final Uint8List war = buildZip([
    ZipTestEntry('WEB-INF/classes/Web.class', classBytes(52)),
    ZipTestEntry('WEB-INF/lib/core.jar', coreJar, deflate: false),
  ]);

  late final Uint8List earBytes = buildZip([
    ZipTestEntry('META-INF/application.xml', '<application/>'.codeUnits),
    ZipTestEntry('web.war', war),
    ZipTestEntry('lib/core.jar', coreJar),
    ZipTestEntry('../../etc/passwd', 'root'.codeUnits),
  ]);

  Future<void> create() async {
    await Directory(p.join(inputDir, 'sub')).create(recursive: true);
    await Directory(p.dirname(extraJar)).create(recursive: true);

    await File(ear).writeAsBytes(earBytes);
    await File(extraJar).writeAsBytes(coreJar);
    await File(p.join(inputDir, 'sub', 'renamed.bin'))
        .writeAsBytes(buildZip([ZipTestEntry('x/Y.class', classBytes(55))]));
    await File(p.join(inputDir, 'sub', 'java.base.jmod'))
        .writeAsBytes(buildZip([ZipTestEntry('classes/java/lang/Object.class', classBytes(65))], prefix: jmodHeader));
    await File(p.join(inputDir, 'Loose.class')).writeAsBytes(classBytes(55, minor: 3));
    await File(p.join(inputDir, 'notes.txt')).writeAsString('not an archive');
    await File(p.join(inputDir, 'tiny')).writeAsBytes([1]);
    await File(p.join(inputDir, 'broken.jar')).writeAsBytes([0x50, 0x4b, 0x03, 0x04, ...List.filled(100, 9)]);
    await File(p.join(inputDir, 'secret.zip')).writeAsBytes(
      buildZip([
        ZipTestEntry('a/Secret.class', classBytes(52), encrypted: true, deflate: false),
        ZipTestEntry('a/Open.class', classBytes(52)),
      ]),
    );
  }

  /// An archive nested [levels] deep (`level0.jar!/level1.jar!/…`).
  static Uint8List nested(int levels) {
    var bytes = buildZip([ZipTestEntry('Deep.class', classBytes(65))]);
    for (var i = levels - 1; i >= 0; i--) {
      bytes = buildZip([ZipTestEntry('level${i + 1}.jar', bytes)]);
    }
    return bytes;
  }
}
