import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/l10n/generated/app_localizations.dart';

/// Top-level tabs of the main window (UI guidelines §9), in display order.
enum DashboardTab {
  overview(Icons.dashboard_outlined),
  archives(Icons.inventory_2_outlined),
  classes(Icons.data_object),
  findings(Icons.report_problem_outlined);

  final IconData icon;

  const DashboardTab(this.icon);

  String label(AppLocalizations l10n) => switch (this) {
    DashboardTab.overview => l10n.dashboardTabOverview,
    DashboardTab.archives => l10n.dashboardTabArchives,
    DashboardTab.classes => l10n.dashboardTabClasses,
    DashboardTab.findings => l10n.dashboardTabFindings,
  };
}
