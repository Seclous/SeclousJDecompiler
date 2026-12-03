import 'dart:async';

import 'package:seclous_jdecompiler/core/bytecode/domain/bytecode_repo.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';

/// In-memory [BytecodeRepo]: returns [output] (or throws [failure]); no `javap` is started.
final class FakeBytecodeRepo implements BytecodeRepo {
  String output;

  /// When set, every request throws this.
  AppException? failure;

  /// When set, requests wait for it.
  Completer<void>? release;

  final calls = <String>[];

  FakeBytecodeRepo({this.output = sample, this.failure});

  static const sample = '''
Compiled from "Invoice.java"
public class com.acme.Invoice {
  private long id;

  public com.acme.Invoice();
    Code:
       0: aload_0
       1: invokespecial #1                  // Method java/lang/Object."<init>":()V
       4: return
}
''';

  @override
  Future<String> disassemble(String sha256, int index, String entryName, {String? javaPath}) async {
    calls.add('$sha256:$entryName:${javaPath ?? ''}');
    if (release case final release?) await release.future;
    if (failure case final failure?) throw failure;
    return output;
  }
}
