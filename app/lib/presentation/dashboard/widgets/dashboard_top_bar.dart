import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/dashboard_tab.dart';

/// Top bar of the main window: back / forward, workspace switcher + top-level tabs on the left, global search +
/// settings on the right.
///
/// When the tabs don't fit next to a minimal search field, they collapse into the selected tab and a
/// three-dots menu listing every tab, so narrow windows never overflow.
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

  /// Opens Search Everywhere (a click on the search field).
  final VoidCallback? onSearch;
  final VoidCallback onSettingsPressed;

  /// Navigation history (Alt+← / Alt+→, mouse buttons 4 / 5); `null` disables the button.
  final VoidCallback? onBack;
  final VoidCallback? onForward;

  const DashboardTopBar({
    required this.selectedTab,
    required this.onTabSelected,
    required this.workspaceName,
    required this.workspaceMenuItems,
    required this.searchUnavailableReason,
    required this.searchFocusNode,
    required this.searchEnabled,
    required this.onSettingsPressed,
    this.onSearch,
    this.onBack,
    this.onForward,
    super.key,
  });

  // Material 3 TextButton: 12 px horizontal padding per side, minimum width 64.
  static const _tabMinWidth = 64.0;
  static const _tabHorizontalPadding = 12.0;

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
          _HistoryButton(
            key: const Key('dashboard.back'),
            tooltip: l10n.dashboardBackTooltip,
            icon: Icons.arrow_back,
            onPressed: onBack,
          ),
          _HistoryButton(
            key: const Key('dashboard.forward'),
            tooltip: l10n.dashboardForwardTooltip,
            icon: Icons.arrow_forward,
            onPressed: onForward,
          ),
          const SizedBox(width: Spacing.s),
          PopupOwner(
            child: MenuAnchor(
              menuChildren: workspaceMenuItems,
              builder: (context, controller, child) => AppTooltip(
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
          ),
          const SizedBox(width: Spacing.m),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final collapsed =
                    _tabStripWidth(context) + Spacing.s + Styling.searchFieldMinWidth > constraints.maxWidth;

                return Row(
                  children: [
                    if (collapsed)
                      Flexible(
                        child: _CollapsedTabs(selectedTab: selectedTab, onTabSelected: onTabSelected),
                      )
                    else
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
                    const SizedBox(width: Spacing.s),
                    // Takes the rest of the row; the search field sits at its right end (max 280 px).
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: Styling.searchFieldWidth),
                          child: _SearchField(
                            focusNode: searchFocusNode,
                            enabled: searchEnabled,
                            onOpen: onSearch,
                            unavailableReason: searchUnavailableReason,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(width: Spacing.s),
          PopupOwner(
            child: IconButton(
              tooltip: l10n.dashboardSettingsTooltip,
              icon: const Icon(Icons.settings_outlined, size: 20),
              onPressed: onSettingsPressed,
            ),
          ),
        ],
      ),
    );
  }

  /// Upper bound of the width the full tab strip needs (labels measured in the bolder, selected weight).
  static double _tabStripWidth(BuildContext context) {
    final l10n = context.l10n;
    final style = (Theme.of(context).textTheme.labelLarge ?? const TextStyle()).copyWith(fontWeight: FontWeight.w600);
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    var width = 0.0;
    for (final tab in DashboardTab.values) {
      final painter = TextPainter(
        text: TextSpan(text: tab.label(l10n), style: style),
        textDirection: textDirection,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();
      width += math.max(_tabMinWidth, painter.width + 2 * _tabHorizontalPadding) + Spacing.xs;
      painter.dispose();
    }
    return width;
  }
}

/// Narrow-window replacement of the tab strip: a three-dots menu listing every tab, then the selected tab.
final class _CollapsedTabs extends StatelessWidget {
  final DashboardTab selectedTab;
  final ValueChanged<DashboardTab> onTabSelected;

  const _CollapsedTabs({required this.selectedTab, required this.onTabSelected});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PopupOwner(
          child: MenuAnchor(
            menuChildren: [
              for (final tab in DashboardTab.values)
                MenuItemButton(
                  key: Key('dashboard.tabMenu.${tab.name}'),
                  leadingIcon: Icon(tab.icon, size: 18),
                  trailingIcon: tab == selectedTab ? const Icon(Icons.check, size: 18) : null,
                  onPressed: () => onTabSelected(tab),
                  child: Text(tab.label(l10n)),
                ),
            ],
            builder: (context, controller, child) => PopupOwner(
              child: IconButton(
                key: const Key('dashboard.tabsMenu'),
                tooltip: l10n.dashboardTabsMenuTooltip,
                icon: const Icon(Icons.more_vert, size: 20),
                onPressed: () => controller.isOpen ? controller.close() : controller.open(),
              ),
            ),
          ),
        ),
        const SizedBox(width: Spacing.xs),
        // Shrinks (ellipsis) when a long label and a wide workspace name leave too little room.
        Flexible(
          child: _NavTab(
            label: selectedTab.label(l10n),
            selected: true,
            onPressed: () => onTabSelected(selectedTab),
            key: Key('dashboard.tab.${selectedTab.name}'),
          ),
        ),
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
        child: Text(label, maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

final class _SearchField extends StatelessWidget {
  final FocusNode focusNode;
  final bool enabled;
  final String unavailableReason;
  final VoidCallback? onOpen;

  const _SearchField({required this.focusNode, required this.enabled, required this.unavailableReason, this.onOpen});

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
        // Opens Search Everywhere: typing happens in the popup.
        readOnly: true,
        onTap: onOpen,
        mouseCursor: SystemMouseCursors.click,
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
    return enabled ? field : AppTooltip(message: unavailableReason, child: field);
  }
}

/// Back / forward button of the navigation history.
final class _HistoryButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  const _HistoryButton({required this.tooltip, required this.icon, required this.onPressed, super.key});

  @override
  Widget build(BuildContext context) => PopupOwner(
    child: IconButton(
      tooltip: tooltip,
      iconSize: 18,
      visualDensity: VisualDensity.compact,
      icon: Icon(icon),
      onPressed: onPressed,
    ),
  );
}
