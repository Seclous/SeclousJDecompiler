import 'package:seclous_jdecompiler/core/inspection/domain/class_info_entity.dart';
import 'package:seclous_jdecompiler/core/inspection/domain/java_descriptors.dart';

/// Java-like outline of a class file without decompiling (F3.2): declaration, fields and method
/// signatures from the descriptors (erased types; generic signatures are not expanded).
abstract final class ClassOutline {
  static String render(ClassInfoEntity c) {
    final out = StringBuffer();
    final kindKeyword = switch (c.kind) {
      ClassKind.interfaceType => 'interface',
      ClassKind.annotationType => '@interface',
      ClassKind.enumType => 'enum',
      ClassKind.recordType => 'record',
      ClassKind.module => 'module',
      ClassKind.classType => 'class',
    };
    final modifiers = [
      for (final m in AccessFlags.classFlagNames(c.accessFlags))
        if (m == 'public' || m == 'final' || (m == 'abstract' && c.kind == ClassKind.classType)) m,
    ];

    final package = c.name.contains('.') ? c.name.substring(0, c.name.lastIndexOf('.')) : null;
    if (package != null && c.kind != ClassKind.module) out.writeln('package $package;\n');

    final header = StringBuffer()
      ..writeAll([...modifiers, kindKeyword, c.kind == ClassKind.module ? c.name : c.simpleName], ' ');
    final superName = c.superClassName;
    if (superName != null &&
        superName != 'java.lang.Object' &&
        c.kind != ClassKind.enumType &&
        c.kind != ClassKind.recordType) {
      header.write(' extends $superName');
    }
    final interfaces = c.interfaceNames.where(
      (i) => c.kind != ClassKind.annotationType || i != 'java.lang.annotation.Annotation',
    );
    if (interfaces.isNotEmpty) {
      header.write(c.kind == ClassKind.interfaceType ? ' extends ' : ' implements ');
      header.writeAll(interfaces, ', ');
    }
    out.writeln('$header {');

    for (final f in c.fields) {
      if (f.isSynthetic) continue;
      out.writeln('    ${field(f)};');
    }
    final methods = c.methods.where((m) => !m.isSynthetic && m.name != '<clinit>').toList();
    if (c.fields.isNotEmpty && methods.isNotEmpty) out.writeln();
    for (final m in methods) {
      out.writeln('    ${method(m, c.simpleName)};');
    }
    if (c.methods.any((m) => m.name == '<clinit>')) out.writeln('    static { … }');
    out.write('}');
    return out.toString();
  }

  /// `private final com.acme.Repo repository`
  static String field(MemberEntity f) =>
      [...AccessFlags.fieldModifiers(f.accessFlags), JavaDescriptors.fieldType(f.descriptor), f.name].join(' ');

  /// `public java.util.List all()`, constructors by the [simpleClassName] (`public Foo(int)`).
  static String method(MemberEntity m, String simpleClassName) {
    final types = JavaDescriptors.methodTypes(m.descriptor);
    final modifiers = AccessFlags.methodModifiers(m.accessFlags);
    final isConstructor = m.name == '<init>';
    final name = isConstructor ? simpleClassName.substring(simpleClassName.lastIndexOf(r'$') + 1) : m.name;
    if (types == null) return [...modifiers, name, m.descriptor].join(' ');
    final varargs = m.accessFlags & AccessFlags.transientOrVarargs != 0 && types.parameters.isNotEmpty;
    final parameters = [
      for (final (i, p) in types.parameters.indexed)
        varargs && i == types.parameters.length - 1 && p.endsWith('[]') ? '${p.substring(0, p.length - 2)}...' : p,
    ];
    return [...modifiers, if (!isConstructor) types.returnType, '$name(${parameters.join(', ')})'].join(' ');
  }

  /// Short form for member lists: `finalize(long)`, `repository : InvoiceRepository`.
  static String memberLabel(MemberEntity m, {required bool isMethod, required String simpleClassName}) {
    if (!isMethod) return '${m.name} : ${JavaDescriptors.simpleName(JavaDescriptors.fieldType(m.descriptor))}';
    final types = JavaDescriptors.methodTypes(m.descriptor);
    final name = m.name == '<init>' ? simpleClassName.substring(simpleClassName.lastIndexOf(r'$') + 1) : m.name;
    if (types == null) return '$name${m.descriptor}';
    return '$name(${types.parameters.map(JavaDescriptors.simpleName).join(', ')})';
  }
}
