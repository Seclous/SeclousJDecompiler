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
  String get commonCancel => 'Cancel';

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
  String get dashboardSearchNotIndexed => 'Search is available once the workspace has been scanned.';

  @override
  String get dashboardNotScannedTitle => 'Nothing to show yet';

  @override
  String get dashboardNotScannedMessage => 'This view fills once the workspace inputs have been scanned.';

  @override
  String get workspaceNew => 'New workspace…';

  @override
  String get workspaceOpen => 'Open workspace…';

  @override
  String get workspaceClose => 'Close workspace';

  @override
  String get workspaceRecentTitle => 'Recent workspaces';

  @override
  String get workspaceRecentForget => 'Remove from list';

  @override
  String get workspaceAddFiles => 'Add files…';

  @override
  String get workspaceAddFolder => 'Add folder…';

  @override
  String get workspaceAddInputs => 'Add inputs';

  @override
  String get workspaceInputsTitle => 'Inputs';

  @override
  String get workspaceInputsEmpty => 'No inputs yet. Add the files and folders you want to analyse.';

  @override
  String get workspaceInputKindFile => 'File';

  @override
  String get workspaceInputKindDirectory => 'Folder';

  @override
  String workspaceSummary(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count inputs',
      one: '1 input',
      zero: 'No inputs',
    );
    return '$_temp0 · created $date';
  }

  @override
  String get dashboardTabUnavailableMessage => 'This view is not available yet.';

  @override
  String get scanStart => 'Scan';

  @override
  String get scanRescan => 'Rescan';

  @override
  String get scanNoInputs => 'Add inputs to scan.';

  @override
  String get scanJobTitle => 'Scan';

  @override
  String get scanCancelling => 'Cancelling…';

  @override
  String scanDiscovering(String count) {
    return 'Looking for files… $count found';
  }

  @override
  String scanProgress(String done, String total, String archives, String elapsed) {
    return '$done / $total files · $archives archives · $elapsed';
  }

  @override
  String get scanCancelled => 'The scan was cancelled. The previous results are unchanged.';

  @override
  String get scanNotScannedTitle => 'Not scanned yet';

  @override
  String get scanNotScannedMessage =>
      'Scan the inputs to find archives, nested archives and classes. Inputs are only read, never changed.';

  @override
  String get extractStart => 'Extract';

  @override
  String get extractNotScanned => 'Scan the inputs before extracting.';

  @override
  String get extractAllDone => 'All archives are extracted.';

  @override
  String get extractJobTitle => 'Extraction';

  @override
  String extractProgress(String done, String total, String files, String size, String elapsed) {
    return '$done / $total archives · $files files · $size · $elapsed';
  }

  @override
  String get extractCancelled => 'The extraction was cancelled. Archives extracted so far are kept.';

  @override
  String get extractionCardTitle => 'Extraction';

  @override
  String get extractionNoneMessage =>
      'Extract the archives to look inside them. Every entry is written byte for byte into the workspace and verified with CRC32; the inputs are never changed.';

  @override
  String extractionStatus(String extracted, String total) {
    return '$extracted of $total unique archives extracted';
  }

  @override
  String extractionFiles(String files, String size) {
    return '$files files · $size';
  }

  @override
  String extractionProblems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries were skipped or failed verification (see findings)',
      one: '1 entry was skipped or failed verification (see findings)',
    );
    return '$_temp0';
  }

  @override
  String get extractionFolder => 'Folder';

  @override
  String overviewLastScan(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count inputs',
      one: '1 input',
      zero: 'No inputs',
    );
    return '$_temp0 · last scan $date';
  }

  @override
  String get overviewStatArchives => 'Archives';

  @override
  String overviewStatArchivesUnique(String count) {
    return '$count unique (SHA-256)';
  }

  @override
  String get overviewStatClasses => 'Classes';

  @override
  String overviewStatClassesVersions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Java versions',
      one: '1 Java version',
      zero: 'No Java versions',
    );
    return '$_temp0';
  }

  @override
  String get overviewStatNesting => 'Max nesting';

  @override
  String overviewStatNestingLimit(int limit) {
    return 'limit $limit';
  }

  @override
  String get overviewStatFindings => 'Findings';

  @override
  String overviewStatFindingsSplit(String errors, String warnings) {
    return 'Errors: $errors · Warnings: $warnings';
  }

  @override
  String get overviewLargestArchives => 'Largest archives';

  @override
  String get overviewColumnArchive => 'Archive';

  @override
  String get overviewColumnClasses => 'Classes';

  @override
  String get overviewColumnJava => 'Java';

  @override
  String get overviewColumnSize => 'Size';

  @override
  String get overviewColumnLocations => 'Locations';

  @override
  String get overviewNoArchives => 'No archives found.';

  @override
  String get overviewJavaVersions => 'Classes by Java version';

  @override
  String overviewJavaVersionBar(String version, String count) {
    return 'Java $version: $count classes';
  }

  @override
  String get overviewNoClasses => 'No classes found.';

  @override
  String get overviewLatestFindings => 'Latest findings';

  @override
  String get overviewNoFindings => 'No findings.';

  @override
  String get findingSeverityError => 'Error';

  @override
  String get findingSeverityWarning => 'Warning';

  @override
  String get createWorkspaceTitle => 'New workspace';

  @override
  String get createWorkspaceDirectoryLabel => 'Directory';

  @override
  String get createWorkspaceDirectoryHelp =>
      'An empty or new folder. It will hold the extracted files, decompiled sources and the database.';

  @override
  String get createWorkspaceDirectoryNone => 'No directory chosen';

  @override
  String get createWorkspaceBrowse => 'Browse…';

  @override
  String get createWorkspaceNameLabel => 'Name';

  @override
  String get createWorkspaceInputsHelp =>
      'Files and folders to analyse. They are only read, never changed. You can add more later.';

  @override
  String get createWorkspaceRemoveInput => 'Remove input';

  @override
  String get createWorkspaceCreate => 'Create';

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
  String errorChecksumMismatch(String path) {
    return '$path does not match its checksum. It was extracted exactly as stored, but the archive is probably damaged.';
  }

  @override
  String errorArchiveChanged(String path) {
    return '$path has changed since the last scan and was not extracted. Rescan to pick up the new content.';
  }

  @override
  String errorEntryWriteFailed(String path) {
    return '$path could not be written to the workspace.';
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
  String errorWorkspaceNotFound(String path) {
    return '$path does not contain a workspace.';
  }

  @override
  String errorWorkspaceCorrupt(String path) {
    return 'The workspace database in $path is damaged and cannot be read.';
  }

  @override
  String errorWorkspaceDirectoryNotEmpty(String path) {
    return '$path is not empty. Choose an empty or new folder for the workspace.';
  }

  @override
  String errorWorkspaceOverlapsInput(String workspace, String input) {
    return 'The workspace $workspace and the input $input must not lie inside each other.';
  }

  @override
  String errorInputNotFound(String path) {
    return 'The input $path does not exist.';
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
