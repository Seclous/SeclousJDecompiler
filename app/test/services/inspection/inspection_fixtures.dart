import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../../helpers/class_file_builder.dart';
import '../../helpers/zip_builder.dart';

/// `app.ear` → `web.war` → `WEB-INF/lib/billing-core-3.4.1.jar` (manifest, pom.properties, classes,
/// multi-release, signature), plus a duplicate of the jar on disk, a corrupt jar and a fat jar.
final class InspectionFixtures {
  final String root;

  InspectionFixtures(this.root);

  String get inputDir => p.join(root, 'inputs');
  String get ear => p.join(inputDir, 'app.ear');
  String get broken => p.join(inputDir, 'broken.jar');

  static const manifest =
      'Manifest-Version: 1.0\r\nMulti-Release: true\r\nAutomatic-Module-Name: com.acme.billing\r\n\r\n';
  static const pom = 'groupId=com.acme\nartifactId=billing-core\nversion=3.4.1\n';

  late final Uint8List coreJar = buildZip([
    ZipTestEntry('META-INF/MANIFEST.MF', utf8.encode(manifest)),
    ZipTestEntry('META-INF/maven/com.acme/billing-core/pom.properties', utf8.encode(pom)),
    ZipTestEntry('META-INF/CERT.SF', utf8.encode('Signature-Version: 1.0\n')),
    ZipTestEntry.dir('com/acme/billing/'),
    ZipTestEntry(
      'com/acme/billing/InvoiceService.class',
      buildClassFile(name: 'com/acme/billing/InvoiceService', sourceFile: 'InvoiceService.java'),
    ),
    ZipTestEntry('com/acme/billing/Broken.class', [0xCA, 0xFE, 0xBA, 0xBE, 0, 0, 0, 61, 0]),
    ZipTestEntry('META-INF/versions/21/com/acme/billing/InvoiceService.class', buildClassFile(major: 65)),
    ZipTestEntry('notes.txt', utf8.encode('hello inspection')),
  ]);

  late final Uint8List war = buildZip([
    ZipTestEntry('WEB-INF/classes/Web.class', buildClassFile(name: 'Web', major: 52)),
    ZipTestEntry('WEB-INF/lib/billing-core-3.4.1.jar', coreJar),
  ]);

  late final Uint8List earBytes = buildZip([
    ZipTestEntry('web.war', war, deflate: false),
    ZipTestEntry('../evil.txt', utf8.encode('x')),
  ]);

  late final Uint8List fatJar = buildZip([
    ZipTestEntry('META-INF/maven/org.a/a/pom.properties', utf8.encode('version=1\n')),
    ZipTestEntry('META-INF/maven/org.b/b/pom.properties', utf8.encode('version=2\n')),
  ]);

  Future<void> create() async {
    await Directory(inputDir).create(recursive: true);
    await File(ear).writeAsBytes(earBytes);
    await File(p.join(inputDir, 'copy-of-core.jar')).writeAsBytes(coreJar);
    await File(broken).writeAsBytes([0x50, 0x4b, 0x03, 0x04, ...List.filled(100, 9)]);
    await File(p.join(inputDir, 'fat.jar')).writeAsBytes(fatJar);
  }
}
