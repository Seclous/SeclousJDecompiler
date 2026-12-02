import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';

/// Centered empty state: icon, title, explanation and an optional primary action (UI guidelines §6).
final class EmptyStateView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const EmptyStateView({required this.icon, required this.title, required this.message, this.action, super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: Spacing.l),
            Text(title, style: theme.textTheme.headlineMedium, textAlign: TextAlign.center),
            const SizedBox(height: Spacing.s),
            Text(message, style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: Spacing.l), action!],
          ],
        ),
      ),
    );
  }
}
