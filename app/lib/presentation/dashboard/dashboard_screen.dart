import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/routes.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/empty_state_view.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/dashboard_tab.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/dashboard_status_bar.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/widgets/dashboard_top_bar.dart';

/// Main window frame (UI guidelines §9, `mockups/3-dashboard.html`): top bar with the top-level tabs,
/// the selected tab's page and the status bar.
///
/// There is no workspace feature yet, so every tab shows the "no workspace" empty state and the
/// workspace switcher and search are disabled.
final class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

final class _DashboardScreenState extends State<DashboardScreen> {
  final _searchFocusNode = FocusNode(debugLabel: 'dashboard.search');
  DashboardTab _selectedTab = DashboardTab.overview;

  @override
  void dispose() {
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _openSettings() => Navigator.of(context).pushNamed(Routes.settings);

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): _searchFocusNode.requestFocus,
        const SingleActivator(LogicalKeyboardKey.comma, control: true): _openSettings,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: Column(
            children: [
              DashboardTopBar(
                selectedTab: _selectedTab,
                onTabSelected: (tab) => setState(() => _selectedTab = tab),
                workspaceName: null,
                onWorkspaceSwitcherPressed: null,
                searchFocusNode: _searchFocusNode,
                searchEnabled: false,
                onSettingsPressed: _openSettings,
              ),
              Expanded(
                // IndexedStack keeps each tab's state (scroll position, filters) while switching.
                child: IndexedStack(
                  index: _selectedTab.index,
                  children: [for (final tab in DashboardTab.values) _TabPage(tab: tab)],
                ),
              ),
              const DashboardStatusBar(workspacePath: null),
            ],
          ),
        ),
      ),
    );
  }
}

/// Placeholder page of one tab until its feature exists: page header + "no workspace" empty state.
final class _TabPage extends StatelessWidget {
  final DashboardTab tab;

  const _TabPage({required this.tab});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Padding(
      key: Key('dashboard.page.${tab.name}'),
      padding: const EdgeInsets.symmetric(horizontal: Spacing.xl, vertical: Spacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tab.label(l10n), style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
          Expanded(
            child: EmptyStateView(icon: tab.icon, title: l10n.dashboardEmptyTitle, message: l10n.dashboardEmptyMessage),
          ),
        ],
      ),
    );
  }
}
