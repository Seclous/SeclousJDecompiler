import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/dashboard_tab.dart';

/// Top bar of the main window: logo, workspace switcher, top-level tabs, global search, settings.
final class DashboardTopBar extends StatelessWidget {
  final DashboardTab selectedTab;
  final ValueChanged<DashboardTab> onTabSelected;

  /// Label of the open workspace, or `null` when none is open.
  final String? workspaceName;

  /// Entries of the workspace menu (new, open, recent, close); the switcher button opens it.
  final List<Widget> workspaceMenuItems;

  /// Tooltip of the disabled search field (why it's unavailable).
  final String searchUnavailableReason;

  final FocusNode searchFocusNode;
  final bool searchEnabled;
  final VoidCallback onSettingsPressed;

  const DashboardTopBar({
    required this.selectedTab,
    required this.onTabSelected,
    required this.workspaceName,
    required this.workspaceMenuItems,
    required this.searchUnavailableReason,
    required this.searchFocusNode,
    required this.searchEnabled,
    required this.onSettingsPressed,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Container(
      height: Styling.topBarHeight,
      padding: const EdgeInsets.symmetric(horizontal: Spacing.m),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(bottom: BorderSide(color: theme.colorScheme.outlineVariant)),
      ),
      child: Row(
        children: [
          const _Logo(),
          const SizedBox(width: Spacing.m),
          MenuAnchor(
            menuChildren: workspaceMenuItems,
            builder: (context, controller, child) => Tooltip(
              message: l10n.dashboardWorkspaceSwitcherTooltip,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: Styling.workspaceSwitcherMaxWidth),
                child: TextButton.icon(
                  key: const Key('dashboard.workspaceSwitcher'),
                  onPressed: () => controller.isOpen ? controller.close() : controller.open(),
                  icon: const Icon(Icons.arrow_drop_down, size: 20),
                  label: Text(workspaceName ?? l10n.dashboardWorkspaceNone, overflow: TextOverflow.ellipsis),
                  style: TextButton.styleFrom(
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    foregroundColor: theme.colorScheme.onSurfaceVariant,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Styling.controlRadius)),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: Spacing.m),
          // Tabs scroll and the search field shrinks, so narrow windows never overflow.
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final tab in DashboardTab.values)
                    Padding(
                      padding: const EdgeInsets.only(right: Spacing.xs),
                      child: _NavTab(
                        label: tab.label(l10n),
                        selected: tab == selectedTab,
                        onPressed: () => onTabSelected(tab),
                        key: Key('dashboard.tab.${tab.name}'),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: Spacing.s),
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Styling.searchFieldWidth),
              child: _SearchField(
                focusNode: searchFocusNode,
                enabled: searchEnabled,
                unavailableReason: searchUnavailableReason,
              ),
            ),
          ),
          const SizedBox(width: Spacing.s),
          IconButton(
            tooltip: l10n.dashboardSettingsTooltip,
            icon: const Icon(Icons.settings_outlined, size: 20),
            onPressed: onSettingsPressed,
          ),
        ],
      ),
    );
  }
}

final class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary,
            borderRadius: BorderRadius.circular(Styling.controlRadius),
          ),
          child: Text(
            'J',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: Spacing.s),
        Text(context.l10n.appTitle, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
      ],
    );
  }
}

final class _NavTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onPressed;

  const _NavTab({required this.label, required this.selected, required this.onPressed, super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      selected: selected,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: selected ? colorScheme.primary.withValues(alpha: Styling.selectedTabAlpha) : null,
          foregroundColor: selected ? colorScheme.onSurface : colorScheme.onSurfaceVariant,
          textStyle: TextStyle(fontWeight: selected ? FontWeight.w600 : FontWeight.w400),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Styling.controlRadius)),
        ),
        child: Text(label),
      ),
    );
  }
}

final class _SearchField extends StatelessWidget {
  final FocusNode focusNode;
  final bool enabled;
  final String unavailableReason;

  const _SearchField({required this.focusNode, required this.enabled, required this.unavailableReason});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final codeStyle = theme.extension<CodeTheme>()!.textStyle;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(Styling.controlRadius),
      borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
    );

    final field = SizedBox(
      height: 30,
      child: TextField(
        key: const Key('dashboard.search'),
        focusNode: focusNode,
        enabled: enabled,
        style: theme.textTheme.bodyMedium,
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: theme.colorScheme.surfaceContainerHighest,
          contentPadding: const EdgeInsets.symmetric(horizontal: Spacing.s, vertical: Spacing.s),
          prefixIcon: const Icon(Icons.search, size: 16),
          prefixIconConstraints: const BoxConstraints(minWidth: 32),
          hintText: l10n.dashboardSearchHint,
          hintStyle: theme.textTheme.bodySmall,
          suffixIcon: Padding(
            padding: const EdgeInsets.only(right: Spacing.s),
            child: Text(
              l10n.dashboardSearchShortcut,
              style: codeStyle.copyWith(fontSize: 10, color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          suffixIconConstraints: const BoxConstraints(),
          border: border,
          enabledBorder: border,
          disabledBorder: border,
          focusedBorder: border.copyWith(borderSide: BorderSide(color: theme.colorScheme.primary)),
        ),
      ),
    );

    // UI guidelines §6: unavailable features are disabled with a tooltip that explains why.
    return enabled ? field : Tooltip(message: unavailableReason, child: field);
  }
}
