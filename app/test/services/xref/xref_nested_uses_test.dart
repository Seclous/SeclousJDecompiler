import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:seclous_jdecompiler/services/classfile/class_file_in.dart';
import 'package:seclous_jdecompiler/services/scan/scan_service.dart';
import 'package:seclous_jdecompiler/services/workspace/workspace_store_service.dart';
import 'package:seclous_jdecompiler/services/xref/xref_service.dart';

/// `uses(withNested: true)`: the link targets of a decompiled source (F5.3) include what its nested classes
/// reference (they are shown in the same source).
void main() {
  late Directory temp;
  late WorkspaceStoreService store;
  late XrefService service;
  late String appSha;
  late String modelSha;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('xref_nested_uses_test_');
    final inputs = await Directory(p.join(temp.path, 'inputs')).create();
    for (final name in ['acme-app.jar', 'acme-model.jar']) {
      await File(p.join('test', 'fixtures', 'decompile', name)).copy(p.join(inputs.path, name));
    }
    appSha = crypto.sha256.convert(await File(p.join(inputs.path, 'acme-app.jar')).readAsBytes()).toString();
    modelSha = crypto.sha256.convert(await File(p.join(inputs.path, 'acme-model.jar')).readAsBytes()).toString();
    store = WorkspaceStoreService();
    await store.create(directory: p.join(temp.path, 'ws'), name: 'ws', inputs: [inputs.path]);
    expect(await ScanService(store).scan(onProgress: (_) {}), isTrue);
    service = XrefService(store);
    expect(await service.index(onProgress: (_) {}), isTrue);
  });

  tearDown(() async {
    await store.close();
    await temp.delete(recursive: true);
  });

  test('withNested adds the references of nested and anonymous classes', () async {
    const invoice = 'com/acme/app/Invoice.class';
    final own = {for (final u in await service.uses(appSha, invoice)) u.className};
    final all = {for (final u in await service.uses(appSha, invoice, withNested: true)) u.className: u};

    // System.out.println is only called inside the anonymous Invoice$1.
    expect(own, isNot(contains('java/io/PrintStream')));
    expect(all.keys, containsAll([...own, 'java/io/PrintStream']));
    expect(all['com/acme/model/Money']!.archiveSha256, modelSha);
    expect(all['com/acme/model/Money']!.entryName, 'com/acme/model/Money.class');
    expect(all[r'com/acme/app/Invoice$Line']!.archiveSha256, appSha);
  });

  test('a class with a similar name prefix is not taken for a nested class', () async {
    // `Invoice$` is the prefix; `InvoiceX` would not match even if it existed, and Money has no nested classes.
    final money = await service.uses(modelSha, 'com/acme/model/Money.class', withNested: true);
    final plain = await service.uses(modelSha, 'com/acme/model/Money.class');
    expect(money.map((u) => u.className), plain.map((u) => u.className));
  });

  test('memberReferences: fields and methods of classes in scanned archives, nested classes included', () async {
    final refs = await service.memberReferences(appSha, 'com/acme/app/Invoice.class');
    final labels = {for (final r in refs) '${r.ownerClass}.${r.name}${r.descriptor}'};
    expect(
      labels,
      containsAll([
        'com/acme/model/Money.plus(Lcom/acme/model/Money;)Lcom/acme/model/Money;',
        r'com/acme/app/Invoice$Line.price()Lcom/acme/model/Money;',
        r'com/acme/app/Invoice$Line.text()Ljava/lang/String;',
      ]),
    );
    // The class's own members are included (`this.lines`); JDK owners have no archive.
    expect(labels, contains('com/acme/app/Invoice.linesLjava/util/List;'));
    expect(labels.where((l) => l.startsWith('java/')), isEmpty);
    final plus = refs.firstWhere((r) => r.name == 'plus');
    expect((plus.archiveSha256, plus.entryName), (modelSha, 'com/acme/model/Money.class'));
    expect(plus.archivePath, endsWith('acme-model.jar'));
  });

  test("a private member's users include its own class; a class is never its own user or dependency", () async {
    const invoice = 'com/acme/app/Invoice';
    final users = await service.usedBy(
      invoice,
      memberKind: MemberRefKindIn.field,
      memberName: 'lines',
      memberDescriptor: 'Ljava/util/List;',
    );
    // `lines` is private: used by Invoice itself (initializer, add, total) and once by its anonymous class.
    final counts = {for (final u in users) u.className: u.useCount};
    expect(counts, {invoice: 3, r'com/acme/app/Invoice$1': 1});
    // A method reference (`Line::price`, an invokedynamic bootstrap argument) counts as a use.
    final price = await service.usedBy(
      r'com/acme/app/Invoice$Line',
      memberKind: MemberRefKindIn.method,
      memberName: 'price',
      memberDescriptor: '()Lcom/acme/model/Money;',
    );
    expect({for (final u in price) u.className: u.useCount}, containsPair(invoice, 1));

    expect((await service.usedBy(invoice)).map((u) => u.className), isNot(contains(invoice)));
    final uses = await service.uses(appSha, 'com/acme/app/Invoice.class');
    expect(uses.map((u) => u.className), isNot(contains(invoice)));
  });
}
