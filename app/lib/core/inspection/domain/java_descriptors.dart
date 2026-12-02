/// Class-file names and descriptors (JVMS §4.2, §4.3) in Java source notation.
abstract final class JavaDescriptors {
  static const _primitives = {
    'B': 'byte',
    'C': 'char',
    'D': 'double',
    'F': 'float',
    'I': 'int',
    'J': 'long',
    'S': 'short',
    'Z': 'boolean',
    'V': 'void',
  };

  /// `com/acme/Foo` → `com.acme.Foo`; array class names (`[Ljava/lang/String;`) → `java.lang.String[]`.
  static String className(String internalName) =>
      internalName.startsWith('[') ? fieldType(internalName) : internalName.replaceAll('/', '.');

  /// `java.lang.String` → `String`, `com.acme.Outer$Inner` → `Outer$Inner`.
  static String simpleName(String className) => className.substring(className.lastIndexOf('.') + 1);

  /// One field descriptor: `I` → `int`, `[[Ljava/lang/String;` → `java.lang.String[][]`.
  /// Malformed descriptors are returned unchanged.
  static String fieldType(String descriptor) {
    final (type, end) = _parse(descriptor, 0);
    return type == null || end != descriptor.length ? descriptor : type;
  }

  /// A method descriptor `(I[Ljava/lang/String;)V` → (`[int, java.lang.String[]]`, `void`);
  /// `null` if malformed.
  static ({List<String> parameters, String returnType})? methodTypes(String descriptor) {
    if (!descriptor.startsWith('(')) return null;
    final parameters = <String>[];
    var i = 1;
    while (i < descriptor.length && descriptor[i] != ')') {
      final (type, end) = _parse(descriptor, i);
      if (type == null) return null;
      parameters.add(type);
      i = end;
    }
    if (i >= descriptor.length) return null;
    final (returnType, end) = _parse(descriptor, i + 1);
    if (returnType == null || end != descriptor.length) return null;
    return (parameters: parameters, returnType: returnType);
  }

  /// Parses one type at [start]; returns it and the index after it, or `(null, start)` if malformed.
  static (String?, int) _parse(String d, int start) {
    var i = start;
    var dims = 0;
    while (i < d.length && d[i] == '[') {
      dims++;
      i++;
    }
    if (i >= d.length) return (null, start);
    String type;
    if (_primitives[d[i]] case final primitive?) {
      if (d[i] == 'V' && dims > 0) return (null, start);
      type = primitive;
      i++;
    } else if (d[i] == 'L') {
      final end = d.indexOf(';', i);
      if (end < 0 || end == i + 1) return (null, start);
      type = d.substring(i + 1, end).replaceAll('/', '.');
      i = end + 1;
    } else {
      return (null, start);
    }
    return ('$type${'[]' * dims}', i);
  }
}
