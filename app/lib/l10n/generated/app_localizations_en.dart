// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Java Decompiler';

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
  String get dashboardTabFindings => 'Diagnostics';

  @override
  String get dashboardWorkspaceNone => 'No workspace';

  @override
  String get dashboardWorkspaceSwitcherTooltip => 'Switch workspace';

  @override
  String get dashboardSearchHint => 'Search…';

  @override
  String get dashboardSearchShortcut => 'Ctrl+Shift+F';

  @override
  String get dashboardSearchUnavailable => 'Open a workspace to search.';

  @override
  String get dashboardTabsMenuTooltip => 'All views';

  @override
  String get dashboardSettingsTooltip => 'Settings (Ctrl+,)';

  @override
  String get dashboardBackTooltip => 'Back (Alt+←)';

  @override
  String get dashboardForwardTooltip => 'Forward (Alt+→)';

  @override
  String get dashboardStatusNoWorkspace => 'No workspace open';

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
      other: '$count entries were skipped or failed verification (see Diagnostics)',
      one: '1 entry was skipped or failed verification (see Diagnostics)',
    );
    return '$_temp0';
  }

  @override
  String get extractionFolder => 'Folder';

  @override
  String get decompileStart => 'Decompile';

  @override
  String get decompileNotScanned => 'Scan the inputs before decompiling.';

  @override
  String get decompileAllDone => 'All archives are decompiled.';

  @override
  String get decompileJobTitle => 'Decompilation';

  @override
  String decompileProgress(
    String done,
    String total,
    String archives,
    String archivesTotal,
    String failed,
    String elapsed,
  ) {
    return '$done / $total classes · $archives / $archivesTotal archives · $failed failed · $elapsed';
  }

  @override
  String get decompileCancelled => 'The decompilation was cancelled. Classes decompiled so far are kept.';

  @override
  String get decompileArchive => 'Decompile archive';

  @override
  String get decompileBusy => 'Another job is running.';

  @override
  String get decompilationCardTitle => 'Decompilation';

  @override
  String get decompilationNoneMessage =>
      'Classes are decompiled when you open them (Vineflower, CFR as fallback), or all at once with Decompile. Needs Java 17 or newer.';

  @override
  String decompilationStatus(String done, String total) {
    return '$done of $total archives completely decompiled';
  }

  @override
  String decompilationClasses(String count, String fallback) {
    return '$count classes cached · $fallback via CFR';
  }

  @override
  String decompilationFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count classes could not be decompiled (see Diagnostics)',
      one: '1 class could not be decompiled (see Diagnostics)',
    );
    return '$_temp0';
  }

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
  String get overviewStatFindings => 'Diagnostics';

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
  String get overviewLatestFindings => 'Latest diagnostics';

  @override
  String get overviewNoFindings => 'No diagnostics.';

  @override
  String get findingSeverityError => 'Error';

  @override
  String get findingSeverityWarning => 'Warning';

  @override
  String get findingTypeArchiveCorrupt => 'Archive corrupt';

  @override
  String get findingTypeUnsupportedArchive => 'Unsupported archive';

  @override
  String get findingTypePathTraversal => 'Path traversal rejected';

  @override
  String get findingTypeNestingTooDeep => 'Nesting too deep';

  @override
  String get findingTypePermissionDenied => 'Permission denied';

  @override
  String get findingTypeInputNotFound => 'Input not found';

  @override
  String get findingTypeChecksumMismatch => 'Checksum mismatch';

  @override
  String get findingTypeArchiveChanged => 'Archive changed';

  @override
  String get findingTypeWriteFailed => 'Write failed';

  @override
  String get findingTypeDecompilerFailed => 'Decompiler failed';

  @override
  String get findingTypeDecompilerTimeout => 'Decompiler timeout';

  @override
  String get findingTypeClassFileCorrupt => 'Class file corrupt';

  @override
  String get findingTypeUnknown => 'Other';

  @override
  String get findingJobScan => 'Scan';

  @override
  String get findingJobExtract => 'Extraction';

  @override
  String get findingJobIndex => 'Index';

  @override
  String get findingJobDecompile => 'Decompilation';

  @override
  String get findingJobUnknown => 'Other';

  @override
  String get findingsFilterHint => 'Filter by path or message…';

  @override
  String findingsSeverityAll(String count) {
    return 'All $count';
  }

  @override
  String findingsSeverityErrors(String count) {
    return 'Errors $count';
  }

  @override
  String findingsSeverityWarnings(String count) {
    return 'Warnings $count';
  }

  @override
  String get findingsTypeAll => 'All types';

  @override
  String findingsTypeChip(String type, String count) {
    return '$type $count';
  }

  @override
  String get findingsColumnSeverity => 'Severity';

  @override
  String get findingsColumnType => 'Type';

  @override
  String get findingsColumnItem => 'Item';

  @override
  String get findingsColumnJob => 'Job';

  @override
  String get findingsColumnTime => 'Time';

  @override
  String findingsShown(String shown, String total) {
    return '$shown of $total diagnostics';
  }

  @override
  String get findingsEmptyTitle => 'No diagnostics';

  @override
  String get findingsEmptyMessage => 'Scanning, extraction, indexing and decompilation found no problems.';

  @override
  String get findingsNoMatch => 'No diagnostics match the filter.';

  @override
  String get findingsClearFilter => 'Clear filter';

  @override
  String get findingsSelectHint => 'Select a diagnostic to see its details.';

  @override
  String get findingsDetailTitle => 'Diagnostic';

  @override
  String get findingsDetailSeverity => 'Severity';

  @override
  String get findingsDetailType => 'Type';

  @override
  String get findingsDetailPath => 'Path';

  @override
  String get findingsDetailArchive => 'Archive';

  @override
  String get findingsDetailSha256 => 'SHA-256';

  @override
  String get findingsDetailJob => 'Job';

  @override
  String get findingsDetailTime => 'Time';

  @override
  String get findingsDetailTechnical => 'Technical details';

  @override
  String get findingsArchiveGone => 'The archive is no longer in the inventory (rescanned or input removed).';

  @override
  String get findingsOpenArchive => 'Open archive';

  @override
  String get findingsOpenClass => 'Open class';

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
  String get settingsLayoutLabel => 'Layout';

  @override
  String get settingsLayoutHelp => 'Panel widths you change by dragging a divider are remembered.';

  @override
  String get settingsLayoutReset => 'Reset layout';

  @override
  String get settingsLayoutResetDone => 'Layout reset';

  @override
  String get settingsJavaLabel => 'Java for the decompiler';

  @override
  String get settingsJavaHelp =>
      'Java 17 or newer. Enter a Java home, its bin folder or the java executable — or leave it empty to use JAVA_HOME, then PATH.';

  @override
  String get settingsJavaPath => 'Java path';

  @override
  String get settingsJavaAutomatic => 'Automatic (JAVA_HOME, then PATH)';

  @override
  String get settingsJavaBrowse => 'Browse…';

  @override
  String get settingsJavaApply => 'Apply';

  @override
  String get settingsJavaReset => 'Detect automatically';

  @override
  String get settingsJavaRedetect => 'Detect again';

  @override
  String get settingsJavaDetecting => 'Looking for Java…';

  @override
  String settingsJavaFound(String version, String source) {
    return 'Java $version ($source)';
  }

  @override
  String get settingsJavaSourceConfigured => 'configured path';

  @override
  String get settingsJavaSourceJavaHome => 'from JAVA_HOME';

  @override
  String get settingsJavaSourcePath => 'from PATH';

  @override
  String get settingsJavaNoJavap => 'No javap found (a JRE, not a JDK): the bytecode view will not be available.';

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
    return '$path has changed since the last scan. Rescan to pick up the new content.';
  }

  @override
  String errorEntryWriteFailed(String path) {
    return '$path could not be written to the workspace.';
  }

  @override
  String errorClassFileCorrupt(String path) {
    return '$path is not a readable class file.';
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
  String get errorDecompilerUnavailable => 'The decompiler could not be started. Check the Java setting.';

  @override
  String get errorDisassemblerUnavailable => 'The bytecode view needs a JDK (javap). Choose a JDK in the settings.';

  @override
  String errorDisassemblerFailed(String className) {
    return 'javap could not disassemble $className.';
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

  @override
  String get commonYes => 'Yes';

  @override
  String get commonNo => 'No';

  @override
  String get commonCopied => 'Copied';

  @override
  String get commonExpand => 'Expand';

  @override
  String get commonCollapse => 'Collapse';

  @override
  String get commonResizePane => 'Drag to resize, double-click to reset';

  @override
  String get commonExpandAll => 'Expand all';

  @override
  String get commonCollapseAll => 'Collapse all';

  @override
  String get commonFilterHint => 'Filter';

  @override
  String get commonNothingFound => 'Nothing matches the filter.';

  @override
  String get overviewShowAll => 'Show all';

  @override
  String archivesTitleCount(String count) {
    return 'Archives ($count)';
  }

  @override
  String get archivesFilterHint => 'Filter by name, path, GAV or SHA-256';

  @override
  String get archivesNested => 'Nested';

  @override
  String get archivesFlat => 'Flat';

  @override
  String get archivesNoMatch => 'No archive matches the filter.';

  @override
  String get archivesColumnArchive => 'Archive';

  @override
  String get archivesColumnGav => 'Maven GAV';

  @override
  String get archivesColumnFindings => 'Diagnostics';

  @override
  String get archivesColumnSha256 => 'SHA-256';

  @override
  String get archivesFacetType => 'Type';

  @override
  String get archivesFacetJava => 'Java version';

  @override
  String get archivesFacetStatus => 'Status';

  @override
  String archivesJavaVersion(String version) {
    return 'Java $version';
  }

  @override
  String get archivesNoClasses => 'No classes';

  @override
  String get archivesStatusFindings => 'With diagnostics';

  @override
  String get archivesStatusDuplicates => 'Duplicates';

  @override
  String get archivesStatusExtracted => 'Extracted';

  @override
  String get archivesStatusSigned => 'Signed';

  @override
  String get archivesStatusMultiRelease => 'Multi-release';

  @override
  String get archivesClearFilters => 'Clear filters';

  @override
  String get archiveTabOverview => 'Overview';

  @override
  String archiveTabClasses(int count) {
    return 'Classes ($count)';
  }

  @override
  String archiveTabFiles(int count) {
    return 'Files ($count)';
  }

  @override
  String archiveTabNested(int count) {
    return 'Nested archives ($count)';
  }

  @override
  String archiveTabFindings(int count) {
    return 'Diagnostics ($count)';
  }

  @override
  String archiveAutomaticModule(String name) {
    return 'module $name';
  }

  @override
  String get archiveMultiRelease => 'Multi-release';

  @override
  String get archiveSigned => 'Signed';

  @override
  String archiveDuplicateCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count locations', one: '1 location');
    return '$_temp0';
  }

  @override
  String get archiveNotExtracted => 'Not extracted';

  @override
  String archiveChecksumMismatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count checksum mismatches',
      one: '1 checksum mismatch',
    );
    return '$_temp0';
  }

  @override
  String get archiveVerified => 'CRC32 verified';

  @override
  String archivePackages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count packages',
      one: '1 package',
      zero: 'No packages',
    );
    return '$_temp0';
  }

  @override
  String get archiveStatEntries => 'Entries';

  @override
  String archiveUncompressed(String size) {
    return '$size uncompressed';
  }

  @override
  String archiveMajor(String major) {
    return 'major $major';
  }

  @override
  String get archivePackagesTitle => 'Packages';

  @override
  String get archiveNoPackages => 'No classes.';

  @override
  String archiveClassCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count classes', one: '1 class');
    return '$_temp0';
  }

  @override
  String archiveTabPackages(int count) {
    return 'Packages ($count)';
  }

  @override
  String archiveShowAllPackages(int count) {
    return 'Show all $count';
  }

  @override
  String get archiveColumnPackage => 'Package';

  @override
  String archiveMorePackages(int count) {
    return '+$count more';
  }

  @override
  String get archiveCopyManifest => 'Copy manifest';

  @override
  String get archiveNoManifest => 'No manifest.';

  @override
  String get archiveIdentity => 'Identity';

  @override
  String get archiveCopySha256 => 'Copy SHA-256';

  @override
  String get archiveCopyPath => 'Copy path';

  @override
  String get archiveBreadcrumbRoot => 'All archives';

  @override
  String get archiveNone => 'none';

  @override
  String archiveReleases(String releases) {
    return 'Yes · Java $releases';
  }

  @override
  String archiveLocations(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Locations ($count)', one: 'Location');
    return '$_temp0';
  }

  @override
  String get archiveExtraction => 'Extraction';

  @override
  String get archiveExtractedTo => 'Folder';

  @override
  String get archiveExtractedAt => 'Extracted';

  @override
  String archiveExtractedFiles(String count, String size) {
    return '$count files · $size';
  }

  @override
  String get archiveProblems => 'Skipped entries';

  @override
  String get archiveColumnCompressed => 'Compressed';

  @override
  String get archiveColumnVerified => 'Verified';

  @override
  String get archiveNoNested => 'This archive contains no other archives.';

  @override
  String get classViewDefaultPackage => '(default package)';

  @override
  String get classViewTreeLocate => 'Select opened class';

  @override
  String classViewReleasePackage(String package, String release) {
    return '$package (Java $release)';
  }

  @override
  String get classViewPick => 'Pick a class on the left.';

  @override
  String get classViewInfo => 'Class info';

  @override
  String get classViewCloseTab => 'Close';

  @override
  String get classViewCloseOthers => 'Close others';

  @override
  String get classViewCloseLeft => 'Close tabs to the left';

  @override
  String get classViewCloseRight => 'Close tabs to the right';

  @override
  String get classViewCloseAll => 'Close all';

  @override
  String classViewTabsMenuTooltip(int count) {
    return 'All open classes ($count)';
  }

  @override
  String get classViewOutline => 'Outline';

  @override
  String get classViewSource => 'Source';

  @override
  String get classViewBytecode => 'Bytecode';

  @override
  String get classViewCodeShortcuts => 'Find: Ctrl+F · Go to line: Ctrl+G';

  @override
  String get classViewHex => 'Hex';

  @override
  String get sourceByVineflower => 'Decompiled with Vineflower';

  @override
  String get sourceByCfr => 'Decompiled with CFR (Vineflower failed)';

  @override
  String sourceNestedNote(String className) {
    return 'Shown as part of $className';
  }

  @override
  String get sourceDecompiling => 'Decompiling…';

  @override
  String get sourceFailedTitle => 'This class could not be decompiled';

  @override
  String get sourceFailedMessage => 'Vineflower and CFR both failed. The outline and hex views still work.';

  @override
  String get sourceRetry => 'Decompile again';

  @override
  String get sourceCopy => 'Copy source';

  @override
  String get sourceLinksNeedIndex => 'Build the index on the overview to make type and member names clickable.';

  @override
  String get sourceMemberMenuTitle => 'Show usages of';

  @override
  String sourceUsesPosition(int index, int count, String name) {
    return 'Use $index of $count · $name';
  }

  @override
  String sourceUsesCount(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count uses', one: '1 use');
    return '$_temp0 · $name';
  }

  @override
  String sourceUsesNone(String name) {
    return 'No use of $name found in this source';
  }

  @override
  String get sourceUsesPrevious => 'Previous use';

  @override
  String get sourceUsesNext => 'Next use';

  @override
  String get sourceUsesClose => 'Close';

  @override
  String get usagesShowUses => 'Show the individual uses';

  @override
  String get usagesHideUses => 'Hide the individual uses';

  @override
  String get usagesSitesNone => 'No use found in the decompiled source';

  @override
  String usagesSiteLine(int line) {
    return 'Line $line';
  }

  @override
  String get bytecodeByJavap => 'Disassembled with javap -c -p';

  @override
  String get bytecodeCopy => 'Copy bytecode';

  @override
  String get bytecodeRunning => 'Running javap…';

  @override
  String get sourceDetails => 'Details';

  @override
  String get sourceChooseJava => 'Choose Java…';

  @override
  String get sourceOpenSettings => 'Settings';

  @override
  String get classKindClass => 'Class';

  @override
  String get classKindInterface => 'Interface';

  @override
  String get classKindAnnotation => 'Annotation';

  @override
  String get classKindEnum => 'Enum';

  @override
  String get classKindRecord => 'Record';

  @override
  String get classKindModule => 'Module';

  @override
  String get classInfoName => 'Name';

  @override
  String get classInfoKind => 'Kind';

  @override
  String get classInfoVersion => 'Version';

  @override
  String classInfoVersionValue(String version, String java) {
    return '$version · Java $java';
  }

  @override
  String get classInfoAccess => 'Access';

  @override
  String get classInfoExtends => 'Extends';

  @override
  String get classInfoImplements => 'Implements';

  @override
  String get classInfoSourceFile => 'Source file';

  @override
  String get classInfoSignature => 'Signature';

  @override
  String get classInfoDebug => 'Debug info';

  @override
  String classInfoDebugValue(String lines, String locals) {
    return 'Lines: $lines · Locals: $locals';
  }

  @override
  String get classInfoDeprecated => 'Deprecated';

  @override
  String get classInfoConstantPool => 'Constant pool';

  @override
  String classInfoFields(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fields',
      one: '1 field',
      zero: 'No fields',
    );
    return '$_temp0';
  }

  @override
  String classInfoMethods(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count methods',
      one: '1 method',
      zero: 'No methods',
    );
    return '$_temp0';
  }

  @override
  String get entryText => 'Text';

  @override
  String get entryNotText => 'This entry is not text.';

  @override
  String get entryStored => 'stored';

  @override
  String entryDeflated(String size) {
    return 'deflated · $size';
  }

  @override
  String entryTruncated(String shown, String total) {
    return 'Showing the first $shown of $total.';
  }

  @override
  String get xrefStart => 'Index';

  @override
  String get xrefBuild => 'Build index';

  @override
  String get xrefBusy => 'Not available while a scan or an index run is in progress.';

  @override
  String get xrefNotScanned => 'Scan the inputs first.';

  @override
  String get xrefAllDone => 'Every archive is indexed.';

  @override
  String get xrefJobTitle => 'Building the cross-reference index';

  @override
  String xrefProgress(String done, String total, String classes, String elapsed) {
    return '$done / $total archives · $classes classes · $elapsed';
  }

  @override
  String get xrefCancelled => 'Indexing was cancelled. Archives indexed so far are kept.';

  @override
  String get xrefCardTitle => 'Cross-reference index';

  @override
  String get xrefNoneMessage =>
      'Not built yet. Index the archives to see who uses which class, archive dependencies and unresolved references.';

  @override
  String xrefStatus(String done, String total) {
    return '$done of $total archives indexed';
  }

  @override
  String xrefCounts(String classes, String refs, String deps) {
    return '$classes classes · $refs references · $deps dependencies';
  }

  @override
  String xrefUnresolvedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count referenced classes were not found in any archive',
      one: '1 referenced class was not found in any archive',
    );
    return '$_temp0';
  }

  @override
  String get classViewUsages => 'Usages';

  @override
  String get usagesNotIndexed =>
      'This archive is not in the cross-reference index yet. Build the index to see who uses this class.';

  @override
  String get usagesOf => 'Usages of';

  @override
  String get usagesWholeClass => 'class';

  @override
  String usagesUseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count uses', one: '1 use');
    return '$_temp0';
  }

  @override
  String usagesUsedBy(String count) {
    return 'Used by ($count)';
  }

  @override
  String usagesUses(String count) {
    return 'Uses ($count)';
  }

  @override
  String get usagesNoneUsedBy => 'No indexed class references it.';

  @override
  String get usagesNoneUses => 'It references no other classes.';

  @override
  String get usagesPlatform => 'JDK';

  @override
  String get usagesUnresolved => 'not found';

  @override
  String get usagesUnresolvedHint => 'Referenced but not found in any scanned archive.';

  @override
  String get archiveTabDependencies => 'Dependencies';

  @override
  String get archiveDependenciesNotIndexed => 'This archive is not in the cross-reference index yet.';

  @override
  String dependenciesDependsOn(int count) {
    return 'Depends on ($count)';
  }

  @override
  String dependenciesUsedBy(int count) {
    return 'Used by ($count)';
  }

  @override
  String get dependenciesNoneDependsOn => 'Depends on no other scanned archive.';

  @override
  String get dependenciesNoneUsedBy => 'No scanned archive depends on it.';

  @override
  String dependenciesRefs(String refs, String classes) {
    return '$refs refs · $classes classes';
  }

  @override
  String get dependencyViewGraph => 'Graph';

  @override
  String get dependencyViewList => 'List';

  @override
  String dependencyGraphMore(int count) {
    return '+$count more – show list';
  }

  @override
  String dependencyGraphPlatform(int count) {
    return 'JDK · $count classes';
  }

  @override
  String dependencyGraphUnresolved(int count) {
    return 'Unresolved · $count classes';
  }

  @override
  String dependencyGraphClasses(String count) {
    return '$count classes';
  }

  @override
  String unresolvedTitle(int count) {
    return 'Unresolved references ($count)';
  }

  @override
  String get unresolvedTitlePlain => 'Unresolved references';

  @override
  String get unresolvedHint => 'Referenced but not found in any scanned archive (JDK classes excluded).';

  @override
  String get unresolvedNone => 'Every referenced class was found.';

  @override
  String unresolvedRefs(String refs) {
    return '$refs refs';
  }

  @override
  String unresolvedRefsInArchives(String refs, int archives) {
    String _temp0 = intl.Intl.pluralLogic(archives, locale: localeName, other: '$archives archives', one: '1 archive');
    return '$refs refs · $_temp0';
  }

  @override
  String unresolvedMore(int count) {
    return 'Show $count more';
  }

  @override
  String get commonClose => 'Close';

  @override
  String get searchTabAll => 'All';

  @override
  String get searchTabClasses => 'Classes';

  @override
  String get searchTabMembers => 'Members';

  @override
  String get searchTabFiles => 'Files';

  @override
  String get searchTabArchives => 'Archives';

  @override
  String get searchEverywhereHint =>
      'Type a class, member, file or archive name (* wildcard, StrUt = StringUtils, Foo:42)';

  @override
  String get searchGoToFileHint => 'Type a file name or path (* wildcard, config/*.xml, Foo.java:42)';

  @override
  String get searchEverywhereEmpty => 'Start typing to search the whole workspace.';

  @override
  String get searchEverywhereFooter =>
      '↑↓ select · Enter open · Tab next tab · Esc close · Ctrl+Shift+F all · Ctrl+Shift+N files';

  @override
  String get searchNothingFound => 'Nothing found.';

  @override
  String get searchNeedsIndex =>
      'Classes, members and files are searchable once the workspace is indexed (Overview → Index). Archives can be found already.';

  @override
  String get searchInvalidRegex => 'Invalid regular expression';

  @override
  String get searchMatchCase => 'Match case';

  @override
  String get searchWholeWords => 'Whole words';

  @override
  String get searchRegex => 'Regular expression (otherwise * matches anything)';

  @override
  String get searchTabText => 'Text';

  @override
  String get searchTextHint => 'Type the text to find in sources and files (* wildcard)';

  @override
  String get searchTextEmpty =>
      'Searches decompiled sources, text files (XML, properties, manifests, …) and the string constants of classes not decompiled yet.';

  @override
  String get searchTextNeedsIndex => 'File contents are searchable once the workspace is indexed (Overview → Index).';

  @override
  String searchTextSummary(int matches, int files) {
    String _temp0 = intl.Intl.pluralLogic(matches, locale: localeName, other: '$matches matches', one: '1 match');
    String _temp1 = intl.Intl.pluralLogic(files, locale: localeName, other: '$files files', one: '1 file');
    return '$_temp0 in $_temp1';
  }

  @override
  String searchTextProgress(int searched, int total) {
    return 'Searching… $searched / $total files';
  }

  @override
  String searchTextTruncated(String count) {
    return 'stopped after $count matches';
  }

  @override
  String searchTextNotIndexed(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count archives are', one: '1 archive is');
    return '$_temp0 not indexed yet (Overview → Index)';
  }

  @override
  String searchTextConstantsNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count classes are', one: '1 class is');
    return '$_temp0 not decompiled: only their string constants and member names were searched (decompile them to search their source)';
  }

  @override
  String get searchTextConstantsOnly => 'constants only';

  @override
  String get findHint => 'Find in this file';

  @override
  String get findNoMatches => 'No matches';

  @override
  String findPosition(int index, int count) {
    return '$index / $count';
  }

  @override
  String get findPrevious => 'Previous match (Shift+F3)';

  @override
  String get findNext => 'Next match (F3)';

  @override
  String get findClose => 'Close (Esc)';

  @override
  String goToLineHint(int count) {
    return 'Go to line (1–$count)';
  }

  @override
  String get goToLineInvalid => 'Enter a line number';

  @override
  String get goToLineGo => 'Go';

  @override
  String get archiveFindInArchive => 'Search in archive';

  @override
  String get archiveFindInArchiveTooltip => 'Search the classes, members and files of this archive';

  @override
  String get searchFilterMask => 'File mask';

  @override
  String get searchFilterMaskHint => '*.java, *.xml, !*Test*';

  @override
  String get searchFilterArchiveHint => 'Type to find an archive by name or path';

  @override
  String get searchFilterAllArchives => 'All archives';

  @override
  String get searchFilterArchive => 'Archive';

  @override
  String get searchFilterNested => 'Include nested archives';

  @override
  String get searchFilterClear => 'Clear filters';

  @override
  String get searchHistoryTooltip => 'Recent searches (Alt+↓)';

  @override
  String get searchHistoryClear => 'Clear recent searches';

  @override
  String get searchPin => 'Pin results';

  @override
  String get searchPinTooltip => 'Keep these results in a panel while you browse (Ctrl+Enter)';

  @override
  String get searchResultsTitle => 'Search results';

  @override
  String searchResultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count results', one: '1 result');
    return '$_temp0';
  }

  @override
  String get searchResultsClose => 'Close search results';

  @override
  String get searchResultsFind => 'Find in results (Ctrl+F)';

  @override
  String get dashboardTabConnections => 'Connections';

  @override
  String get connectionsClassA => 'Class A';

  @override
  String get connectionsClassB => 'Class B';

  @override
  String get connectionsPickClass => 'Choose a class…';

  @override
  String get connectionsSwap => 'Swap class A and class B';

  @override
  String get connectionsFlags => 'Flagged classes';

  @override
  String connectionsFlagsCount(int count) {
    return 'Flagged classes: $count';
  }

  @override
  String get connectionsFlagsTooltip => 'Chains through flagged classes are not shown';

  @override
  String get connectionsFlagsNone => 'No flagged classes';

  @override
  String get connectionsFlagAdd => 'Flag a class…';

  @override
  String get connectionsFlagClear => 'Unflag all';

  @override
  String get connectionsFlag => 'Flag this class (hides the chains through it)';

  @override
  String get connectionsUnflag => 'Unflag this class';

  @override
  String get connectionsFlagHint => 'Right-click to flag';

  @override
  String get connectionsPickFlagTitle => 'Choose a class to flag';

  @override
  String connectionsHiddenCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chains through flagged classes hidden',
      one: '1 chain through flagged classes hidden',
    );
    return '$_temp0';
  }

  @override
  String get connectionsMaxHops => 'Max hops';

  @override
  String get connectionsFind => 'Find';

  @override
  String get connectionsCancel => 'Cancel';

  @override
  String get connectionsSearching => 'Searching for chains…';

  @override
  String get connectionsIntroTitle => 'Find connections between two classes';

  @override
  String get connectionsIntroMessage =>
      'Choose two classes (from any archives) to list every chain of class references from A to B; the swap button shows B to A. Explicit references from the bytecode and implicit links (generic type arguments, reflection strings, configuration files, implementations of an interface) count; the Connection types menu chooses which.';

  @override
  String get connectionsNeedIndexTitle => 'The connection finder needs the index';

  @override
  String get connectionsNeedIndexMessage => 'Build the cross-reference index to search for chains of class references.';

  @override
  String get connectionsNoneTitle => 'No connection found';

  @override
  String connectionsNoneMessage(String from, String to, int hops) {
    return 'No chain of at most $hops hops leads from $from to $to. Try more hops or more connection types, or swap the classes.';
  }

  @override
  String connectionsAllHidden(String from, String to) {
    return 'Every chain from $from to $to runs through a flagged class.';
  }

  @override
  String connectionsOtherDirection(String from, String to, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chains',
      one: '1 chain',
      zero: 'no chains',
    );
    return '$from → $to: $_temp0';
  }

  @override
  String get connectionsShowOther => 'Show';

  @override
  String get connectionsViewChains => 'Chains';

  @override
  String get connectionsViewMeetings => 'Meeting points';

  @override
  String connectionsMeetingsTitle(String a, String b) {
    return 'Meeting points of $a and $b';
  }

  @override
  String connectionsMeetingsSummary(int users, int dependencies) {
    String _temp0 = intl.Intl.pluralLogic(
      users,
      locale: localeName,
      other: '$users common users',
      one: '1 common user',
    );
    String _temp1 = intl.Intl.pluralLogic(
      dependencies,
      locale: localeName,
      other: '$dependencies common dependencies',
      one: '1 common dependency',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get connectionsMeetingsNoneTitle => 'No meeting point found';

  @override
  String connectionsMeetingsNoneMessage(String a, String b, int hops) {
    return 'No class links to both $a and $b, and they link to no class in common, within $hops hops on each side. Chains through flagged classes are left out.';
  }

  @override
  String connectionsMeetingsTruncated(int count) {
    return 'There are more meeting points; only the first $count of each kind are shown. Lower Max hops to narrow the result.';
  }

  @override
  String connectionsCommonUsers(int count) {
    return 'Common users ($count): link to both';
  }

  @override
  String connectionsCommonDependencies(int count) {
    return 'Common dependencies ($count): both link to them';
  }

  @override
  String connectionsMeetingHops(int first, int second) {
    return '$first + $second hops';
  }

  @override
  String get connectionsFromNotIndexed => 'Class A is not in the index. Run Index to add its archive.';

  @override
  String get connectionsToNotIndexed => 'Class B is not in the index. Run Index to add its archive.';

  @override
  String get connectionsSameClass =>
      'Class A and class B are the same class (nested classes count as their outer class).';

  @override
  String connectionsSummary(int count, int hops) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count chains', one: '1 chain');
    String _temp1 = intl.Intl.pluralLogic(hops, locale: localeName, other: '$hops hops', one: '1 hop');
    return '$_temp0 · shortest $_temp1';
  }

  @override
  String connectionsTruncated(int count) {
    return 'More chains exist; only the first $count are shown. Lower Max hops to narrow the result.';
  }

  @override
  String connectionsHops(int hops) {
    String _temp0 = intl.Intl.pluralLogic(hops, locale: localeName, other: '$hops hops', one: '1 hop');
    return '$_temp0';
  }

  @override
  String get connectionsShowChain => 'Show the hops of this chain';

  @override
  String get connectionsHideChain => 'Hide the hops';

  @override
  String get connectionsTypes => 'Connection types';

  @override
  String get connectionsTypesAll => 'All';

  @override
  String connectionsTypesCount(int count, int total) {
    return '$count of $total';
  }

  @override
  String get connectionsTypesExplicit => 'Explicit (bytecode)';

  @override
  String get connectionsTypesImplicit => 'Implicit';

  @override
  String get connectionsTypesSelectAll => 'Select all';

  @override
  String get connectionTypeInheritance => 'Inheritance';

  @override
  String get connectionTypeAnnotation => 'Annotation';

  @override
  String get connectionTypeTypeUse => 'Type use';

  @override
  String get connectionTypeField => 'Field access';

  @override
  String get connectionTypeMethod => 'Method call';

  @override
  String get connectionTypeGeneric => 'Generic type argument';

  @override
  String get connectionTypeReflection => 'Reflection string';

  @override
  String get connectionTypeConfiguration => 'Configuration file';

  @override
  String get connectionTypeDispatch => 'Possible dispatch';

  @override
  String connectionsDispatchSkipped(String names, int limit) {
    return 'No dispatch hops from $names: more than $limit direct subtypes.';
  }

  @override
  String connectionsHopSourceOf(String name) {
    return 'Uses in $name';
  }

  @override
  String get connectionsHopConfigFiles => 'Configuration files';

  @override
  String connectionsConfigLine(int line) {
    return 'Line $line';
  }

  @override
  String get connectionsPickClassATitle => 'Choose class A';

  @override
  String get connectionsPickClassBTitle => 'Choose class B';

  @override
  String get searchPickClassHint => 'Type a class name (* wildcard, StrUt = StringUtils)';

  @override
  String get searchPickClassFooter => '↑↓ select · Enter choose · Esc cancel';
}
