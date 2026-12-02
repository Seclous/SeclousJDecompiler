// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'SeclousJDecompiler';

  @override
  String get commonSettings => 'Settings';

  @override
  String get commonDismiss => 'Dismiss';

  @override
  String get commonDetails => 'Details';

  @override
  String get commonRetry => 'Retry';

  @override
  String get dashboardEmptyTitle => 'No workspace open';

  @override
  String get dashboardEmptyMessage => 'Open or create a workspace to start analysing Java archives.';

  @override
  String get dashboardTabOverview => 'Overview';

  @override
  String get dashboardTabArchives => 'Archives';

  @override
  String get dashboardTabClasses => 'Classes';

  @override
  String get dashboardTabDependencies => 'Dependencies';

  @override
  String get dashboardTabFindings => 'Findings';

  @override
  String get dashboardWorkspaceNone => 'No workspace';

  @override
  String get dashboardWorkspaceSwitcherTooltip => 'Switch workspace';

  @override
  String get dashboardSearchHint => 'Search…';

  @override
  String get dashboardSearchShortcut => 'Ctrl+F';

  @override
  String get dashboardSearchUnavailable => 'Open a workspace to search.';

  @override
  String get dashboardSettingsTooltip => 'Settings (Ctrl+,)';

  @override
  String get dashboardStatusNoWorkspace => 'No workspace open';

  @override
  String get dashboardStatusOffline => 'Offline';

  @override
  String get settingsThemeLabel => 'Appearance';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsLanguageLabel => 'Language';

  @override
  String get settingsLanguageSystem => 'System';

  @override
  String errorArchiveCorrupt(String path) {
    return 'The archive $path is corrupt or truncated.';
  }

  @override
  String errorUnsupportedArchive(String path) {
    return 'The file $path uses an unsupported archive format.';
  }

  @override
  String errorPathTraversalRejected(String entry) {
    return 'The entry $entry was skipped because it points outside its archive.';
  }

  @override
  String errorNestingTooDeep(String path, int maxDepth) {
    return '$path is nested deeper than $maxDepth levels and was skipped.';
  }

  @override
  String get errorJavaNotFound => 'No Java runtime found. Decompiling requires Java 17 or newer.';

  @override
  String errorJavaTooOld(int found, int required) {
    return 'Java $found was found, but decompiling requires Java $required or newer.';
  }

  @override
  String errorDecompilerFailed(String className) {
    return '$className could not be decompiled.';
  }

  @override
  String errorDecompilerTimeout(String className, int seconds) {
    return 'Decompiling $className took longer than $seconds seconds and was stopped.';
  }

  @override
  String errorWorkspaceLocked(String path) {
    return 'The workspace $path is already open in another window.';
  }

  @override
  String errorWorkspaceSchemaMismatch(int found, int expected) {
    return 'This workspace was created by an incompatible version (format $found, expected $expected).';
  }

  @override
  String get errorStorageFull => 'There is not enough free disk space.';

  @override
  String errorPermissionDenied(String path) {
    return 'Access to $path was denied.';
  }

  @override
  String get errorUnexpected => 'An unexpected error occurred.';
}
