import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/scan/domain/java_version.dart';
import 'package:seclous_jdecompiler/presentation/common/format/formatters.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/overview_card.dart';

/// Single-series bar chart: classes per Java version (magnitude → one hue, no legend; the card title
/// names the series). Only the tallest bar carries a value label; every bar has a hover tooltip.
final class JavaVersionChart extends StatelessWidget {
  /// Class count by class-file major version, ascending.
  final Map<int, int> classesByMajor;

  const JavaVersionChart({required this.classesByMajor, super.key});

  static const _plotHeight = 120.0;
  static const _maxBarWidth = 48.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final barColor = theme.extension<StatusTheme>()!.chartBar;
    final labelStyle = theme.textTheme.bodySmall?.copyWith(fontSize: 11);

    if (classesByMajor.isEmpty) {
      return OverviewCard(title: l10n.overviewJavaVersions, child: OverviewEmptyText(l10n.overviewNoClasses));
    }
    final entries = classesByMajor.entries.toList();
    final max = entries.map((e) => e.value).reduce((a, b) => a > b ? a : b);

    return OverviewCard(
      title: l10n.overviewJavaVersions,
      child: SizedBox(
        height: _plotHeight + 40,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final MapEntry(key: major, value: count) in entries)
              Expanded(
                child: AppTooltip(
                  message: l10n.overviewJavaVersionBar(JavaVersion.fromMajor(major), Formatters.count(count, locale)),
                  child: Padding(
                    // Surface gap between adjacent bars.
                    padding: const EdgeInsets.symmetric(horizontal: Spacing.xs),
                    child: Column(
                      key: Key('javaVersionChart.bar.$major'),
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (count == max)
                          Text(Formatters.count(count, locale), style: labelStyle, maxLines: 1)
                        else
                          const SizedBox.shrink(),
                        const SizedBox(height: 2),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: _maxBarWidth),
                          child: Container(
                            height: (count / max * _plotHeight).clamp(2, _plotHeight),
                            decoration: BoxDecoration(
                              color: barColor,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                            ),
                          ),
                        ),
                        // Recessive baseline.
                        Divider(height: 1, color: theme.colorScheme.outlineVariant),
                        const SizedBox(height: Spacing.xs),
                        Text(JavaVersion.fromMajor(major), style: labelStyle, maxLines: 1),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
