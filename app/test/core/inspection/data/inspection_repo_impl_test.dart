import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/inspection/data/inspection_repo_impl.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/class_info_entity.dart';
import 'package:seclous_jdecompiler/services/extraction/extraction_service.dart';
import 'package:seclous_jdecompiler/services/inspection/inspection_service.dart';
import 'package:seclous_jdecompiler/services/scan/scan_service.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';

import '../../../services/inspection/inspection_fixtures.dart';

void main() {
  late Directory temp;
  late InspectionFixtures fixtures;
  late WorkspaceStoreService store;
  late InspectionRepoImpl repo;

  String sha(List<int> bytes) => crypto.sha256.convert(bytes).toString();

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('inspection_repo_test_');
    fixtures = InspectionFixtures(temp.path);
    await fixtures.create();
    store = WorkspaceStoreService();
    repo = InspectionRepoImpl(InspectionService(store));
    await store.create(directory: p.join(temp.path, 'ws'), name: 'ws', inputs: [fixtures.inputDir]);
    expect(await ScanService(store).scan(onProgress: (_) {}), isTrue);
    expect(await ExtractionService(store).extract(onProgress: (_) {}), isTrue);
  });

  tearDown(() async {
    await store.close();
    await temp.delete(recursive: true);
  });

  test('maps the archive list and details to entities', () async {
    final items = await repo.loadArchives();
    final core = items.firstWhere((i) => i.name == 'billing-core-3.4.1.jar');
    expect(core.coordinates.toString(), 'com.acme:billing-core:3.4.1');
    expect((core.depth, core.isDuplicate, core.extracted, core.javaRange), (2, true, true, '17–21'));

    final detail = await repo.loadArchive(core.sha256);
    expect(detail.locations, hasLength(2));
    expect(detail.extraction?.fileCount, 7);
    expect(detail.coordinates?.version, '3.4.1');

    final ear = await repo.loadArchive(sha(fixtures.earBytes));
    expect(ear.nested.single.kind, 'war');
    expect(ear.findings.single.problem, isA<PathTraversalRejected>());
  });

  test('maps content, entry bytes and class files', () async {
    final coreSha = sha(fixtures.coreJar);
    final content = await repo.loadContent(coreSha);
    expect(content.manifestAttribute('Automatic-Module-Name'), 'com.acme.billing');
    expect(content.pomProperties.single.coordinates?.artifactId, 'billing-core');
    expect(content.releases, [21]);
    expect(content.signatureFiles, ['META-INF/CERT.SF']);

    final notes = content.entries.firstWhere((e) => e.name == 'notes.txt');
    final bytes = await repo.readEntry(coreSha, notes);
    expect((bytes.isText, bytes.text, bytes.truncated), (true, 'hello inspection', false));

    final cls = content.entries.firstWhere((e) => e.name == 'com/acme/billing/InvoiceService.class');
    final info = await repo.loadClass(coreSha, cls);
    expect(
      (info.name, info.sourceFile, info.size),
      ('com.acme.billing.InvoiceService', 'InvoiceService.java', cls.size),
    );
    expect(info.kind, ClassKind.classType);

    final broken = content.entries.firstWhere((e) => e.name.endsWith('Broken.class'));
    await expectLater(repo.loadClass(coreSha, broken), throwsA(isA<ClassFileCorrupt>()));
  });

  test('errors leave the repo as AppException', () async {
    await expectLater(repo.loadArchive('0' * 64), throwsA(isA<ArchiveChanged>()));
    await store.close();
    await expectLater(repo.loadArchives(), throwsA(isA<Unexpected>()));
  });
}
