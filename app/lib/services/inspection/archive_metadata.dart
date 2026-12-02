import 'dart:convert';

/// Maven coordinates from a `META-INF/maven/<group>/<artifact>/pom.properties`.
final class MavenCoordinatesIn {
  final String groupId;
  final String artifactId;
  final String version;

  const MavenCoordinatesIn({required this.groupId, required this.artifactId, required this.version});

  @override
  bool operator ==(Object other) =>
      other is MavenCoordinatesIn &&
      other.groupId == groupId &&
      other.artifactId == artifactId &&
      other.version == version;

  @override
  int get hashCode => Object.hash(groupId, artifactId, version);

  @override
  String toString() => '$groupId:$artifactId:$version';
}

/// Reading the metadata files of Java archives (F3.1): `MANIFEST.MF`, `pom.properties`, signature
/// files, multi-release versions. Pure functions, shared by the scanner and the inspection.
abstract final class ArchiveMetadata {
  static const manifestName = 'META-INF/MANIFEST.MF';

  /// Metadata files are small; larger ones are not read (they would not be what they claim to be).
  static const maxMetadataSize = 1024 * 1024;

  static final _pomProperties = RegExp(r'^META-INF/maven/([^/]+)/([^/]+)/pom\.properties$');
  static final _signatureFile = RegExp(r'^META-INF/[^/]+\.(SF|RSA|DSA|EC)$', caseSensitive: false);
  static final _versioned = RegExp(r'^META-INF/versions/(\d+)/');

  static bool isManifest(String entryName) => entryName.toUpperCase() == manifestName;

  static bool isPomProperties(String entryName) => _pomProperties.hasMatch(entryName);

  /// `META-INF/*.SF`, `*.RSA`, `*.DSA`, `*.EC` directly in `META-INF/` (JAR signing).
  static bool isSignatureFile(String entryName) => _signatureFile.hasMatch(entryName);

  /// `21` for `META-INF/versions/21/com/acme/A.class`, otherwise `null`.
  static int? multiReleaseVersion(String entryName) {
    final match = _versioned.firstMatch(entryName);
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  /// Decodes metadata bytes as UTF-8 (manifests are UTF-8 by spec), replacing malformed bytes.
  static String decode(List<int> bytes) => utf8.decode(bytes, allowMalformed: true);

  /// Main-section attributes of a manifest (JAR spec): `Name: value` lines, continuation lines start
  /// with one space, the main section ends at the first empty line. Names keep their spelling; later
  /// duplicates win.
  static Map<String, String> parseManifest(String text) {
    final attributes = <String, String>{};
    String? name;
    final value = StringBuffer();

    void flush() {
      if (name != null) attributes[name!] = value.toString();
      name = null;
      value.clear();
    }

    for (final line in const LineSplitter().convert(text)) {
      if (line.isEmpty) {
        if (name != null || attributes.isNotEmpty) break;
        continue;
      }
      if (line.startsWith(' ')) {
        if (name != null) value.write(line.substring(1));
        continue;
      }
      flush();
      final colon = line.indexOf(':');
      if (colon <= 0) continue;
      name = line.substring(0, colon).trim();
      value.write(line.substring(colon + 1).trimLeft());
    }
    flush();
    return attributes;
  }

  /// Value of the manifest attribute [name] (attribute names are case-insensitive).
  static String? attribute(Map<String, String> attributes, String name) {
    final lower = name.toLowerCase();
    for (final MapEntry(:key, :value) in attributes.entries) {
      if (key.toLowerCase() == lower) return value;
    }
    return null;
  }

  /// `Multi-Release: true` among the manifest [attributes].
  static bool isMultiRelease(Map<String, String> attributes) =>
      attribute(attributes, 'Multi-Release')?.trim().toLowerCase() == 'true';

  /// Last path segment of the innermost nesting level of a display path (`a.ear!/lib/x.jar` → `x.jar`).
  static String fileNameOf(String displayPath) {
    final innermost = displayPath.split('!/').last;
    final segments = innermost.split(RegExp(r'[/\\]')).where((s) => s.isNotEmpty);
    return segments.isEmpty ? innermost : segments.last;
  }

  /// Java `.properties` (the subset `pom.properties` uses): `key=value` or `key: value`, `#`/`!`
  /// comments, backslash line continuation, `\uXXXX` and simple escapes.
  static Map<String, String> parseProperties(String text) {
    final result = <String, String>{};
    final lines = const LineSplitter().convert(text);
    for (var i = 0; i < lines.length; i++) {
      var line = lines[i].trimLeft();
      if (line.isEmpty || line.startsWith('#') || line.startsWith('!')) continue;
      while (_endsWithContinuation(line) && i + 1 < lines.length) {
        line = line.substring(0, line.length - 1) + lines[++i].trimLeft();
      }
      final separator = _separatorIndex(line);
      final key = separator < 0 ? line : line.substring(0, separator).trimRight();
      var rest = separator < 0 ? '' : line.substring(separator + 1).trimLeft();
      if (separator >= 0 && line[separator] == ' ' && (rest.startsWith('=') || rest.startsWith(':'))) {
        rest = rest.substring(1).trimLeft();
      }
      result[_unescape(key)] = _unescape(rest);
    }
    return result;
  }

  /// Coordinates of a `pom.properties` at [entryName] with the parsed [properties]; the path supplies
  /// group and artifact if the file lacks them. `null` without a version.
  static MavenCoordinatesIn? coordinatesOf(String entryName, Map<String, String> properties) {
    final match = _pomProperties.firstMatch(entryName);
    final groupId = properties['groupId'] ?? match?.group(1);
    final artifactId = properties['artifactId'] ?? match?.group(2);
    final version = properties['version'];
    if (groupId == null || artifactId == null || version == null || version.isEmpty) return null;
    return MavenCoordinatesIn(groupId: groupId, artifactId: artifactId, version: version);
  }

  /// The coordinates that describe the archive itself. Fat jars contain the `pom.properties` of
  /// every shaded dependency, so with several candidates only one whose `<artifactId>-<version>`
  /// (or artifact id) starts the file name is taken; otherwise none.
  static MavenCoordinatesIn? pickCoordinates(String fileName, Iterable<MavenCoordinatesIn> candidates) {
    final unique = candidates.toSet();
    if (unique.length == 1) return unique.single;
    final name = fileName.toLowerCase();
    final exact = unique.where((c) => name.startsWith('${c.artifactId}-${c.version}'.toLowerCase())).toList();
    if (exact.length == 1) return exact.single;
    final byArtifact = unique.where((c) => name.startsWith(c.artifactId.toLowerCase())).toList();
    return byArtifact.length == 1 ? byArtifact.single : null;
  }

  static bool _endsWithContinuation(String line) {
    var backslashes = 0;
    for (var i = line.length - 1; i >= 0 && line[i] == r'\'; i--) {
      backslashes++;
    }
    return backslashes.isOdd;
  }

  static int _separatorIndex(String line) {
    for (var i = 0; i < line.length; i++) {
      final c = line[i];
      if (c == r'\') {
        i++;
      } else if (c == '=' || c == ':' || c == ' ' || c == '\t') {
        return i;
      }
    }
    return -1;
  }

  static String _unescape(String value) {
    if (!value.contains(r'\')) return value;
    final out = StringBuffer();
    for (var i = 0; i < value.length; i++) {
      final c = value[i];
      if (c != r'\' || i + 1 >= value.length) {
        out.write(c);
        continue;
      }
      final next = value[++i];
      switch (next) {
        case 't':
          out.write('\t');
        case 'n':
          out.write('\n');
        case 'r':
          out.write('\r');
        case 'f':
          out.write('\f');
        case 'u' when i + 4 < value.length:
          final code = int.tryParse(value.substring(i + 1, i + 5), radix: 16);
          if (code == null) {
            out.write(next);
          } else {
            out.writeCharCode(code);
            i += 4;
          }
        default:
          out.write(next);
      }
    }
    return out.toString();
  }
}
