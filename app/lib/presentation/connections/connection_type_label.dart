import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/core/xref/domain/connection.dart';
import 'package:seclous_jdecompiler/l10n/generated/app_localizations.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';

/// Localized name of a connection type (F12.2).
String connectionTypeLabel(AppLocalizations l10n, ConnectionType type) => switch (type) {
  ConnectionType.inheritance => l10n.connectionTypeInheritance,
  ConnectionType.annotation => l10n.connectionTypeAnnotation,
  ConnectionType.typeUse => l10n.connectionTypeTypeUse,
  ConnectionType.field => l10n.connectionTypeField,
  ConnectionType.method => l10n.connectionTypeMethod,
  ConnectionType.generic => l10n.connectionTypeGeneric,
  ConnectionType.reflection => l10n.connectionTypeReflection,
  ConnectionType.configuration => l10n.connectionTypeConfiguration,
  ConnectionType.dispatch => l10n.connectionTypeDispatch,
};

/// The connection types of a hop as small labels, in [ConnectionType] order; implicit ones outlined only.
final class ConnectionTypeLabels extends StatelessWidget {
  final Set<ConnectionType> types;

  /// Keys `<keyPrefix>.<type name>`.
  final String keyPrefix;

  const ConnectionTypeLabels({required this.types, required this.keyPrefix, super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final style = theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant);
    return Wrap(
      spacing: Spacing.xs,
      runSpacing: 2,
      children: [
        for (final type in ConnectionType.values)
          if (types.contains(type))
            Container(
              key: Key('$keyPrefix.${type.name}'),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: type.isImplicit ? null : scheme.surfaceContainerHighest,
                border: Border.all(color: scheme.outlineVariant),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(connectionTypeLabel(context.l10n, type), style: style),
            ),
      ],
    );
  }
}
