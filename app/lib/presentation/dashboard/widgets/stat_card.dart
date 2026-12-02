import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';

/// Hero-number tile of the overview: label, value, subtitle.
final class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String subtitle;

  /// Optional status icon + color for the value (never color alone).
  final IconData? icon;
  final Color? color;

  const StatCard({required this.label, required this.value, required this.subtitle, this.icon, this.color, super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(Spacing.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.bodySmall, overflow: TextOverflow.ellipsis),
            const SizedBox(height: Spacing.xs),
            Row(
              children: [
                if (icon != null) ...[Icon(icon, size: 22, color: color), const SizedBox(width: Spacing.xs)],
                Flexible(
                  child: Text(
                    value,
                    style: theme.textTheme.headlineMedium?.copyWith(color: color),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Spacing.xs),
            Text(subtitle, style: theme.textTheme.bodySmall, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}
