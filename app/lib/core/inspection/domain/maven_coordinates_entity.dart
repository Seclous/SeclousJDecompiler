/// Maven coordinates (GAV) of an archive, from its `pom.properties`.
final class MavenCoordinatesEntity {
  final String groupId;
  final String artifactId;
  final String version;

  const MavenCoordinatesEntity({required this.groupId, required this.artifactId, required this.version});

  @override
  bool operator ==(Object other) =>
      other is MavenCoordinatesEntity &&
      other.groupId == groupId &&
      other.artifactId == artifactId &&
      other.version == version;

  @override
  int get hashCode => Object.hash(groupId, artifactId, version);

  /// `com.acme:billing-core:3.4.1`
  @override
  String toString() => '$groupId:$artifactId:$version';
}
