import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';

/// Card of the overview with a title row and a body.
final class OverviewCard extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;

  /// Body without padding (tables that draw their own row padding).
  final bool flush;

  const OverviewCard({required this.title, required this.child, this.trailing, this.flush = false, super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Spacing.l, Spacing.m, Spacing.l, Spacing.s),
            child: Row(
              children: [
                Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
                ?trailing,
              ],
            ),
          ),
          const Divider(height: 1),
          if (flush) child else Padding(padding: const EdgeInsets.all(Spacing.l), child: child),
        ],
      ),
    );
  }
}

/// Centered muted text for empty cards.
final class OverviewEmptyText extends StatelessWidget {
  final String text;

  const OverviewEmptyText(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(Spacing.l),
    child: Text(text, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
  );
}
