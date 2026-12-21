import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('de'), Locale('en')];

  /// Application name, shown in the window title.
  ///
  /// In en, this message translates to:
  /// **'Java Decompiler'**
  String get appTitle;

  /// Label/tooltip for opening the settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get commonSettings;

  /// Closes a message.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get commonDismiss;

  /// Expands technical details of an error.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get commonDetails;

  /// Retries a failed action.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// Cancels a dialog.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// Title of the empty state in the main window when no workspace is open.
  ///
  /// In en, this message translates to:
  /// **'No workspace open'**
  String get dashboardEmptyTitle;

  /// Explanation in the empty state in the main window.
  ///
  /// In en, this message translates to:
  /// **'Open or create a workspace to start analysing Java archives.'**
  String get dashboardEmptyMessage;

  /// Main-window tab: workspace overview (home).
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get dashboardTabOverview;

  /// Main-window tab: all archives of the workspace.
  ///
  /// In en, this message translates to:
  /// **'Archives'**
  String get dashboardTabArchives;

  /// Main-window tab: problems found while scanning/decompiling.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get dashboardTabFindings;

  /// Workspace switcher label when no workspace is open.
  ///
  /// In en, this message translates to:
  /// **'No workspace'**
  String get dashboardWorkspaceNone;

  /// Tooltip of the workspace switcher in the top bar.
  ///
  /// In en, this message translates to:
  /// **'Switch workspace'**
  String get dashboardWorkspaceSwitcherTooltip;

  /// Hint text of the global search field in the top bar.
  ///
  /// In en, this message translates to:
  /// **'Search…'**
  String get dashboardSearchHint;

  /// Keyboard shortcut shown in the global search field.
  ///
  /// In en, this message translates to:
  /// **'Ctrl+Shift+F'**
  String get dashboardSearchShortcut;

  /// Tooltip of the disabled global search field.
  ///
  /// In en, this message translates to:
  /// **'Open a workspace to search.'**
  String get dashboardSearchUnavailable;

  /// Tooltip of the three-dots menu that lists the main-window tabs when the window is too narrow to show them.
  ///
  /// In en, this message translates to:
  /// **'All views'**
  String get dashboardTabsMenuTooltip;

  /// Tooltip of the settings button in the top bar, incl. shortcut.
  ///
  /// In en, this message translates to:
  /// **'Settings (Ctrl+,)'**
  String get dashboardSettingsTooltip;

  /// Tooltip of the back button in the top bar (navigation history; also mouse button 4), incl. shortcut.
  ///
  /// In en, this message translates to:
  /// **'Back (Alt+←)'**
  String get dashboardBackTooltip;

  /// Tooltip of the forward button in the top bar (navigation history; also mouse button 5), incl. shortcut.
  ///
  /// In en, this message translates to:
  /// **'Forward (Alt+→)'**
  String get dashboardForwardTooltip;

  /// Status bar text when no workspace is open.
  ///
  /// In en, this message translates to:
  /// **'No workspace open'**
  String get dashboardStatusNoWorkspace;

  /// Tooltip of the disabled global search field while a workspace is open but not scanned.
  ///
  /// In en, this message translates to:
  /// **'Search is available once the workspace has been scanned.'**
  String get dashboardSearchNotIndexed;

  /// Title of a tab page while the open workspace has not been scanned.
  ///
  /// In en, this message translates to:
  /// **'Nothing to show yet'**
  String get dashboardNotScannedTitle;

  /// Explanation on a tab page while the open workspace has not been scanned.
  ///
  /// In en, this message translates to:
  /// **'This view fills once the workspace inputs have been scanned.'**
  String get dashboardNotScannedMessage;

  /// Action/menu item: create a new workspace (opens a dialog).
  ///
  /// In en, this message translates to:
  /// **'New workspace…'**
  String get workspaceNew;

  /// Action/menu item: open an existing workspace directory (opens a folder picker).
  ///
  /// In en, this message translates to:
  /// **'Open workspace…'**
  String get workspaceOpen;

  /// Menu item: close the open workspace.
  ///
  /// In en, this message translates to:
  /// **'Close workspace'**
  String get workspaceClose;

  /// Heading of the list of recently opened workspaces.
  ///
  /// In en, this message translates to:
  /// **'Recent workspaces'**
  String get workspaceRecentTitle;

  /// Tooltip: remove a workspace from the recent list (doesn't delete anything).
  ///
  /// In en, this message translates to:
  /// **'Remove from list'**
  String get workspaceRecentForget;

  /// Action: add input files (opens a file picker).
  ///
  /// In en, this message translates to:
  /// **'Add files…'**
  String get workspaceAddFiles;

  /// Action: add an input folder (opens a folder picker).
  ///
  /// In en, this message translates to:
  /// **'Add folder…'**
  String get workspaceAddFolder;

  /// Overview action: opens a menu to add input files or folders.
  ///
  /// In en, this message translates to:
  /// **'Add inputs'**
  String get workspaceAddInputs;

  /// Heading of the list of workspace inputs (files/folders that are scanned).
  ///
  /// In en, this message translates to:
  /// **'Inputs'**
  String get workspaceInputsTitle;

  /// Shown when the workspace has no inputs.
  ///
  /// In en, this message translates to:
  /// **'No inputs yet. Add the files and folders you want to analyse.'**
  String get workspaceInputsEmpty;

  /// Kind of an input: a single file.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get workspaceInputKindFile;

  /// Kind of an input: a folder that is scanned recursively.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get workspaceInputKindDirectory;

  /// Subtitle of the overview header: number of inputs and creation date.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No inputs} =1{1 input} other{{count} inputs}} · created {date}'**
  String workspaceSummary(int count, String date);

  /// Button: scan the workspace inputs for the first time.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get scanStart;

  /// Button: scan the workspace inputs again (replaces the previous results).
  ///
  /// In en, this message translates to:
  /// **'Rescan'**
  String get scanRescan;

  /// Tooltip of the disabled scan button when the workspace has no inputs.
  ///
  /// In en, this message translates to:
  /// **'Add inputs to scan.'**
  String get scanNoInputs;

  /// Title of the running scan job card.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get scanJobTitle;

  /// Status while a scan is being cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelling…'**
  String get scanCancelling;

  /// Progress while the inputs are walked (total not known yet).
  ///
  /// In en, this message translates to:
  /// **'Looking for files… {count} found'**
  String scanDiscovering(String count);

  /// Progress of a running scan. All values are preformatted.
  ///
  /// In en, this message translates to:
  /// **'{done} / {total} files · {archives} archives · {elapsed}'**
  String scanProgress(String done, String total, String archives, String elapsed);

  /// SnackBar after a scan was cancelled.
  ///
  /// In en, this message translates to:
  /// **'The scan was cancelled. The previous results are unchanged.'**
  String get scanCancelled;

  /// Title on the overview before the first scan.
  ///
  /// In en, this message translates to:
  /// **'Not scanned yet'**
  String get scanNotScannedTitle;

  /// Explanation on the overview before the first scan.
  ///
  /// In en, this message translates to:
  /// **'Scan the inputs to find archives, nested archives and classes. Inputs are only read, never changed.'**
  String get scanNotScannedMessage;

  /// Button: extract the scanned archives that are not extracted yet into the workspace.
  ///
  /// In en, this message translates to:
  /// **'Extract'**
  String get extractStart;

  /// Tooltip of the disabled extract button before the first scan.
  ///
  /// In en, this message translates to:
  /// **'Scan the inputs before extracting.'**
  String get extractNotScanned;

  /// Tooltip of the disabled extract button when nothing is left to extract.
  ///
  /// In en, this message translates to:
  /// **'All archives are extracted.'**
  String get extractAllDone;

  /// Title of the running extraction job card.
  ///
  /// In en, this message translates to:
  /// **'Extraction'**
  String get extractJobTitle;

  /// Progress of a running extraction. All values are preformatted.
  ///
  /// In en, this message translates to:
  /// **'{done} / {total} archives · {files} files · {size} · {elapsed}'**
  String extractProgress(String done, String total, String files, String size, String elapsed);

  /// SnackBar after an extraction was cancelled.
  ///
  /// In en, this message translates to:
  /// **'The extraction was cancelled. Archives extracted so far are kept.'**
  String get extractCancelled;

  /// Title of the overview card that shows how much of the inventory is extracted.
  ///
  /// In en, this message translates to:
  /// **'Extraction'**
  String get extractionCardTitle;

  /// Overview extraction card before anything was extracted.
  ///
  /// In en, this message translates to:
  /// **'Extract the archives to look inside them. Every entry is written byte for byte into the workspace and verified with CRC32; the inputs are never changed.'**
  String get extractionNoneMessage;

  /// Overview extraction card: number of extracted archives. Values are preformatted.
  ///
  /// In en, this message translates to:
  /// **'{extracted} of {total} unique archives extracted'**
  String extractionStatus(String extracted, String total);

  /// Overview extraction card: number and total size of the written files. Values are preformatted.
  ///
  /// In en, this message translates to:
  /// **'{files} files · {size}'**
  String extractionFiles(String files, String size);

  /// Overview extraction card: entries not extracted or with a checksum mismatch.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry was skipped or failed verification (see Diagnostics)} other{{count} entries were skipped or failed verification (see Diagnostics)}}'**
  String extractionProblems(int count);

  /// Label before the path of the folder that holds the extracted archives.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get extractionFolder;

  /// Button: decompile every class that is not decompiled yet.
  ///
  /// In en, this message translates to:
  /// **'Decompile'**
  String get decompileStart;

  /// Tooltip of the disabled decompile button before the first scan.
  ///
  /// In en, this message translates to:
  /// **'Scan the inputs before decompiling.'**
  String get decompileNotScanned;

  /// Tooltip of the disabled decompile button when nothing is left to decompile.
  ///
  /// In en, this message translates to:
  /// **'All archives are decompiled.'**
  String get decompileAllDone;

  /// Title of the running decompilation job card.
  ///
  /// In en, this message translates to:
  /// **'Decompilation'**
  String get decompileJobTitle;

  /// Progress of a running decompilation. All values are preformatted.
  ///
  /// In en, this message translates to:
  /// **'{done} / {total} classes · {archives} / {archivesTotal} archives · {failed} failed · {elapsed}'**
  String decompileProgress(
    String done,
    String total,
    String archives,
    String archivesTotal,
    String failed,
    String elapsed,
  );

  /// SnackBar after a decompilation was cancelled.
  ///
  /// In en, this message translates to:
  /// **'The decompilation was cancelled. Classes decompiled so far are kept.'**
  String get decompileCancelled;

  /// Button in the archive detail: decompile all classes of this archive.
  ///
  /// In en, this message translates to:
  /// **'Decompile archive'**
  String get decompileArchive;

  /// Tooltip of a disabled decompile button while a scan or decompilation runs.
  ///
  /// In en, this message translates to:
  /// **'Another job is running.'**
  String get decompileBusy;

  /// Title of the overview card that shows how much is decompiled.
  ///
  /// In en, this message translates to:
  /// **'Decompilation'**
  String get decompilationCardTitle;

  /// Overview decompilation card before anything was decompiled.
  ///
  /// In en, this message translates to:
  /// **'Classes are decompiled when you open them (Vineflower, CFR as fallback), or all at once with Decompile. Needs Java 17 or newer.'**
  String get decompilationNoneMessage;

  /// Overview decompilation card: archives a batch run finished. Values are preformatted.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} archives completely decompiled'**
  String decompilationStatus(String done, String total);

  /// Overview decompilation card: cached classes and how many the CFR fallback produced. Values are preformatted.
  ///
  /// In en, this message translates to:
  /// **'{count} classes cached · {fallback} via CFR'**
  String decompilationClasses(String count, String fallback);

  /// Overview decompilation card: classes both decompilers failed on.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 class could not be decompiled (see Diagnostics)} other{{count} classes could not be decompiled (see Diagnostics)}}'**
  String decompilationFailed(int count);

  /// Subtitle of the overview header after a scan: number of inputs and time of the last scan.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No inputs} =1{1 input} other{{count} inputs}} · last scan {date}'**
  String overviewLastScan(int count, String date);

  /// Stat card title: number of archive occurrences.
  ///
  /// In en, this message translates to:
  /// **'Archives'**
  String get overviewStatArchives;

  /// Stat card subtitle: number of distinct archives.
  ///
  /// In en, this message translates to:
  /// **'{count} unique (SHA-256)'**
  String overviewStatArchivesUnique(String count);

  /// Stat card title: number of classes.
  ///
  /// In en, this message translates to:
  /// **'Classes'**
  String get overviewStatClasses;

  /// Stat card subtitle: number of distinct Java versions of the classes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No Java versions} =1{1 Java version} other{{count} Java versions}}'**
  String overviewStatClassesVersions(int count);

  /// Stat card title: deepest archive nesting level.
  ///
  /// In en, this message translates to:
  /// **'Max nesting'**
  String get overviewStatNesting;

  /// Stat card subtitle: the nesting depth limit.
  ///
  /// In en, this message translates to:
  /// **'limit {limit}'**
  String overviewStatNestingLimit(int limit);

  /// Stat card title: number of findings.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get overviewStatFindings;

  /// Stat card subtitle: findings by severity.
  ///
  /// In en, this message translates to:
  /// **'Errors: {errors} · Warnings: {warnings}'**
  String overviewStatFindingsSplit(String errors, String warnings);

  /// Card title: archives with the most classes.
  ///
  /// In en, this message translates to:
  /// **'Largest archives'**
  String get overviewLargestArchives;

  /// Table column: archive name.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get overviewColumnArchive;

  /// Table column: number of classes.
  ///
  /// In en, this message translates to:
  /// **'Classes'**
  String get overviewColumnClasses;

  /// Table column: Java version range of the classes.
  ///
  /// In en, this message translates to:
  /// **'Java'**
  String get overviewColumnJava;

  /// Table column: file size.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get overviewColumnSize;

  /// Table column: number of places the archive occurs.
  ///
  /// In en, this message translates to:
  /// **'Locations'**
  String get overviewColumnLocations;

  /// Empty state of the largest-archives card.
  ///
  /// In en, this message translates to:
  /// **'No archives found.'**
  String get overviewNoArchives;

  /// Card title: bar chart of classes per Java version.
  ///
  /// In en, this message translates to:
  /// **'Classes by Java version'**
  String get overviewJavaVersions;

  /// Tooltip/semantics of one bar in the Java version chart.
  ///
  /// In en, this message translates to:
  /// **'Java {version}: {count} classes'**
  String overviewJavaVersionBar(String version, String count);

  /// Empty state of the Java version chart.
  ///
  /// In en, this message translates to:
  /// **'No classes found.'**
  String get overviewNoClasses;

  /// Card title: most recent findings.
  ///
  /// In en, this message translates to:
  /// **'Latest diagnostics'**
  String get overviewLatestFindings;

  /// Empty state of the latest-findings card.
  ///
  /// In en, this message translates to:
  /// **'No diagnostics.'**
  String get overviewNoFindings;

  /// Severity label of a finding.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get findingSeverityError;

  /// Severity label of a finding.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get findingSeverityWarning;

  /// Finding type label (filter, table, detail).
  ///
  /// In en, this message translates to:
  /// **'Archive corrupt'**
  String get findingTypeArchiveCorrupt;

  /// Finding type label (filter, table, detail).
  ///
  /// In en, this message translates to:
  /// **'Unsupported archive'**
  String get findingTypeUnsupportedArchive;

  /// Finding type label (filter, table, detail).
  ///
  /// In en, this message translates to:
  /// **'Path traversal rejected'**
  String get findingTypePathTraversal;

  /// Finding type label (filter, table, detail).
  ///
  /// In en, this message translates to:
  /// **'Nesting too deep'**
  String get findingTypeNestingTooDeep;

  /// Finding type label (filter, table, detail).
  ///
  /// In en, this message translates to:
  /// **'Permission denied'**
  String get findingTypePermissionDenied;

  /// Finding type label (filter, table, detail).
  ///
  /// In en, this message translates to:
  /// **'Input not found'**
  String get findingTypeInputNotFound;

  /// Finding type label (filter, table, detail).
  ///
  /// In en, this message translates to:
  /// **'Checksum mismatch'**
  String get findingTypeChecksumMismatch;

  /// Finding type label (filter, table, detail).
  ///
  /// In en, this message translates to:
  /// **'Archive changed'**
  String get findingTypeArchiveChanged;

  /// Finding type label (filter, table, detail).
  ///
  /// In en, this message translates to:
  /// **'Write failed'**
  String get findingTypeWriteFailed;

  /// Finding type label (filter, table, detail).
  ///
  /// In en, this message translates to:
  /// **'Decompiler failed'**
  String get findingTypeDecompilerFailed;

  /// Finding type label (filter, table, detail).
  ///
  /// In en, this message translates to:
  /// **'Decompiler timeout'**
  String get findingTypeDecompilerTimeout;

  /// Finding type label (filter, table, detail).
  ///
  /// In en, this message translates to:
  /// **'Class file corrupt'**
  String get findingTypeClassFileCorrupt;

  /// Finding type label (filter, table, detail).
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get findingTypeUnknown;

  /// Job that produced a finding.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get findingJobScan;

  /// Job that produced a finding.
  ///
  /// In en, this message translates to:
  /// **'Extraction'**
  String get findingJobExtract;

  /// Job that produced a finding.
  ///
  /// In en, this message translates to:
  /// **'Index'**
  String get findingJobIndex;

  /// Job that produced a finding.
  ///
  /// In en, this message translates to:
  /// **'Decompilation'**
  String get findingJobDecompile;

  /// Job that produced a finding.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get findingJobUnknown;

  /// Hint of the Findings tab text filter.
  ///
  /// In en, this message translates to:
  /// **'Filter by path or message…'**
  String get findingsFilterHint;

  /// Severity filter chip with formatted count.
  ///
  /// In en, this message translates to:
  /// **'All {count}'**
  String findingsSeverityAll(String count);

  /// Severity filter chip with formatted count.
  ///
  /// In en, this message translates to:
  /// **'Errors {count}'**
  String findingsSeverityErrors(String count);

  /// Severity filter chip with formatted count.
  ///
  /// In en, this message translates to:
  /// **'Warnings {count}'**
  String findingsSeverityWarnings(String count);

  /// Type filter: no type selected.
  ///
  /// In en, this message translates to:
  /// **'All types'**
  String get findingsTypeAll;

  /// Type filter chip: type label and formatted count.
  ///
  /// In en, this message translates to:
  /// **'{type} {count}'**
  String findingsTypeChip(String type, String count);

  /// Findings table column.
  ///
  /// In en, this message translates to:
  /// **'Severity'**
  String get findingsColumnSeverity;

  /// Findings table column.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get findingsColumnType;

  /// Findings table column.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get findingsColumnItem;

  /// Findings table column.
  ///
  /// In en, this message translates to:
  /// **'Job'**
  String get findingsColumnJob;

  /// Findings table column.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get findingsColumnTime;

  /// Footer of the findings table (formatted counts).
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total} diagnostics'**
  String findingsShown(String shown, String total);

  /// Findings tab without findings.
  ///
  /// In en, this message translates to:
  /// **'No diagnostics'**
  String get findingsEmptyTitle;

  /// Explanation of the empty Findings tab.
  ///
  /// In en, this message translates to:
  /// **'Scanning, extraction, indexing and decompilation found no problems.'**
  String get findingsEmptyMessage;

  /// Findings table: the filter hides everything.
  ///
  /// In en, this message translates to:
  /// **'No diagnostics match the filter.'**
  String get findingsNoMatch;

  /// Button: reset the findings filter.
  ///
  /// In en, this message translates to:
  /// **'Clear filter'**
  String get findingsClearFilter;

  /// Detail panel without a selection.
  ///
  /// In en, this message translates to:
  /// **'Select a diagnostic to see its details.'**
  String get findingsSelectHint;

  /// Detail panel title.
  ///
  /// In en, this message translates to:
  /// **'Diagnostic'**
  String get findingsDetailTitle;

  /// Detail panel label.
  ///
  /// In en, this message translates to:
  /// **'Severity'**
  String get findingsDetailSeverity;

  /// Detail panel label.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get findingsDetailType;

  /// Detail panel label.
  ///
  /// In en, this message translates to:
  /// **'Path'**
  String get findingsDetailPath;

  /// Detail panel label.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get findingsDetailArchive;

  /// Detail panel label.
  ///
  /// In en, this message translates to:
  /// **'SHA-256'**
  String get findingsDetailSha256;

  /// Detail panel label.
  ///
  /// In en, this message translates to:
  /// **'Job'**
  String get findingsDetailJob;

  /// Detail panel label.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get findingsDetailTime;

  /// Expandable section with the raw error text.
  ///
  /// In en, this message translates to:
  /// **'Technical details'**
  String get findingsDetailTechnical;

  /// Detail panel note when the finding archive cannot be opened.
  ///
  /// In en, this message translates to:
  /// **'The archive is no longer in the inventory (rescanned or input removed).'**
  String get findingsArchiveGone;

  /// Action: open the archive of a finding.
  ///
  /// In en, this message translates to:
  /// **'Open archive'**
  String get findingsOpenArchive;

  /// Action: open the class a finding is about.
  ///
  /// In en, this message translates to:
  /// **'Open class'**
  String get findingsOpenClass;

  /// Title of the dialog that creates a workspace.
  ///
  /// In en, this message translates to:
  /// **'New workspace'**
  String get createWorkspaceTitle;

  /// Label of the workspace directory field.
  ///
  /// In en, this message translates to:
  /// **'Directory'**
  String get createWorkspaceDirectoryLabel;

  /// Help text below the workspace directory field.
  ///
  /// In en, this message translates to:
  /// **'An empty or new folder. It will hold the extracted files, decompiled sources and the database.'**
  String get createWorkspaceDirectoryHelp;

  /// Placeholder of the directory field before one is chosen.
  ///
  /// In en, this message translates to:
  /// **'No directory chosen'**
  String get createWorkspaceDirectoryNone;

  /// Button: choose the workspace directory.
  ///
  /// In en, this message translates to:
  /// **'Browse…'**
  String get createWorkspaceBrowse;

  /// Label of the workspace name field.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get createWorkspaceNameLabel;

  /// Help text of the inputs section in the create dialog.
  ///
  /// In en, this message translates to:
  /// **'Files and folders to analyse. They are only read, never changed. You can add more later.'**
  String get createWorkspaceInputsHelp;

  /// Tooltip: remove an input from the list in the create dialog.
  ///
  /// In en, this message translates to:
  /// **'Remove input'**
  String get createWorkspaceRemoveInput;

  /// Confirms the create-workspace dialog.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get createWorkspaceCreate;

  /// Section title for the theme setting.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsThemeLabel;

  /// Theme option: follow the operating system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// Theme option: light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// Theme option: dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// Section title for the language setting.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageLabel;

  /// Language option: follow the operating system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsLanguageSystem;

  /// Section title for view layout settings (resizable panel widths).
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get settingsLayoutLabel;

  /// Help text in the layout section of the settings.
  ///
  /// In en, this message translates to:
  /// **'Panel widths you change by dragging a divider are remembered.'**
  String get settingsLayoutHelp;

  /// Button: reset all panel widths to their defaults.
  ///
  /// In en, this message translates to:
  /// **'Reset layout'**
  String get settingsLayoutReset;

  /// SnackBar after the layout was reset.
  ///
  /// In en, this message translates to:
  /// **'Layout reset'**
  String get settingsLayoutResetDone;

  /// Settings section: Java runtime used by the decompiler.
  ///
  /// In en, this message translates to:
  /// **'Java for the decompiler'**
  String get settingsJavaLabel;

  /// Help text of the Java path setting.
  ///
  /// In en, this message translates to:
  /// **'Java 17 or newer. Enter a Java home, its bin folder or the java executable — or leave it empty to use JAVA_HOME, then PATH.'**
  String get settingsJavaHelp;

  /// Label of the Java path text field.
  ///
  /// In en, this message translates to:
  /// **'Java path'**
  String get settingsJavaPath;

  /// Hint of the empty Java path field.
  ///
  /// In en, this message translates to:
  /// **'Automatic (JAVA_HOME, then PATH)'**
  String get settingsJavaAutomatic;

  /// Button: pick the Java folder.
  ///
  /// In en, this message translates to:
  /// **'Browse…'**
  String get settingsJavaBrowse;

  /// Button: save the typed Java path.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get settingsJavaApply;

  /// Button: clear the Java path and detect Java automatically.
  ///
  /// In en, this message translates to:
  /// **'Detect automatically'**
  String get settingsJavaReset;

  /// Button: run the Java detection again (e.g. after installing Java).
  ///
  /// In en, this message translates to:
  /// **'Detect again'**
  String get settingsJavaRedetect;

  /// Java status while the detection runs.
  ///
  /// In en, this message translates to:
  /// **'Looking for Java…'**
  String get settingsJavaDetecting;

  /// Java status: detected version and where it was found.
  ///
  /// In en, this message translates to:
  /// **'Java {version} ({source})'**
  String settingsJavaFound(String version, String source);

  /// Java found at the configured path.
  ///
  /// In en, this message translates to:
  /// **'configured path'**
  String get settingsJavaSourceConfigured;

  /// Java found via the JAVA_HOME environment variable.
  ///
  /// In en, this message translates to:
  /// **'from JAVA_HOME'**
  String get settingsJavaSourceJavaHome;

  /// Java found on the PATH.
  ///
  /// In en, this message translates to:
  /// **'from PATH'**
  String get settingsJavaSourcePath;

  /// Java status note when javap is missing.
  ///
  /// In en, this message translates to:
  /// **'No javap found (a JRE, not a JDK): the bytecode view will not be available.'**
  String get settingsJavaNoJavap;

  /// Error: an archive could not be read.
  ///
  /// In en, this message translates to:
  /// **'The archive {path} is corrupt or truncated.'**
  String errorArchiveCorrupt(String path);

  /// Error: archive format/feature not supported (e.g. encryption).
  ///
  /// In en, this message translates to:
  /// **'The file {path} uses an unsupported archive format.'**
  String errorUnsupportedArchive(String path);

  /// Error: zip-slip entry rejected.
  ///
  /// In en, this message translates to:
  /// **'The entry {entry} was skipped because it points outside its archive.'**
  String errorPathTraversalRejected(String entry);

  /// Error: nesting depth limit exceeded.
  ///
  /// In en, this message translates to:
  /// **'{path} is nested deeper than {maxDepth} levels and was skipped.'**
  String errorNestingTooDeep(String path, int maxDepth);

  /// Error/finding: an extracted entry's CRC32 or size differs from the value declared in its archive.
  ///
  /// In en, this message translates to:
  /// **'{path} does not match its checksum. It was extracted exactly as stored, but the archive is probably damaged.'**
  String errorChecksumMismatch(String path);

  /// Error/finding: an archive file no longer matches the SHA-256 recorded by the scan (or was removed).
  ///
  /// In en, this message translates to:
  /// **'{path} has changed since the last scan. Rescan to pick up the new content.'**
  String errorArchiveChanged(String path);

  /// Error/finding: an archive entry could not be written to disk during extraction.
  ///
  /// In en, this message translates to:
  /// **'{path} could not be written to the workspace.'**
  String errorEntryWriteFailed(String path);

  /// Error: a .class entry could not be parsed (bad magic, truncated, malformed constant pool).
  ///
  /// In en, this message translates to:
  /// **'{path} is not a readable class file.'**
  String errorClassFileCorrupt(String path);

  /// Error: no Java found.
  ///
  /// In en, this message translates to:
  /// **'No Java runtime found. Decompiling requires Java 17 or newer.'**
  String get errorJavaNotFound;

  /// Error: Java version too old.
  ///
  /// In en, this message translates to:
  /// **'Java {found} was found, but decompiling requires Java {required} or newer.'**
  String errorJavaTooOld(int found, int required);

  /// Error: decompilation failed.
  ///
  /// In en, this message translates to:
  /// **'{className} could not be decompiled.'**
  String errorDecompilerFailed(String className);

  /// Error: decompiler timeout.
  ///
  /// In en, this message translates to:
  /// **'Decompiling {className} took longer than {seconds} seconds and was stopped.'**
  String errorDecompilerTimeout(String className, int seconds);

  /// Error: the decompiler bridge process could not be started.
  ///
  /// In en, this message translates to:
  /// **'The decompiler could not be started. Check the Java setting.'**
  String get errorDecompilerUnavailable;

  /// Error: the configured Java has no javap.
  ///
  /// In en, this message translates to:
  /// **'The bytecode view needs a JDK (javap). Choose a JDK in the settings.'**
  String get errorDisassemblerUnavailable;

  /// Error: javap failed or timed out.
  ///
  /// In en, this message translates to:
  /// **'javap could not disassemble {className}.'**
  String errorDisassemblerFailed(String className);

  /// Error: workspace in use.
  ///
  /// In en, this message translates to:
  /// **'The workspace {path} is already open in another window.'**
  String errorWorkspaceLocked(String path);

  /// Error: workspace DB schema version mismatch.
  ///
  /// In en, this message translates to:
  /// **'This workspace was created by an incompatible version (format {found}, expected {expected}).'**
  String errorWorkspaceSchemaMismatch(int found, int expected);

  /// Error: the chosen directory is not a workspace of this app.
  ///
  /// In en, this message translates to:
  /// **'{path} does not contain a workspace.'**
  String errorWorkspaceNotFound(String path);

  /// Error: workspace DB unreadable.
  ///
  /// In en, this message translates to:
  /// **'The workspace database in {path} is damaged and cannot be read.'**
  String errorWorkspaceCorrupt(String path);

  /// Error: a new workspace needs an empty directory.
  ///
  /// In en, this message translates to:
  /// **'{path} is not empty. Choose an empty or new folder for the workspace.'**
  String errorWorkspaceDirectoryNotEmpty(String path);

  /// Error: workspace inside an input or input inside the workspace.
  ///
  /// In en, this message translates to:
  /// **'The workspace {workspace} and the input {input} must not lie inside each other.'**
  String errorWorkspaceOverlapsInput(String workspace, String input);

  /// Error: an input file/folder is missing.
  ///
  /// In en, this message translates to:
  /// **'The input {path} does not exist.'**
  String errorInputNotFound(String path);

  /// Error: disk full.
  ///
  /// In en, this message translates to:
  /// **'There is not enough free disk space.'**
  String get errorStorageFull;

  /// Error: OS denied access.
  ///
  /// In en, this message translates to:
  /// **'Access to {path} was denied.'**
  String errorPermissionDenied(String path);

  /// Error: anything without a more specific message.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred.'**
  String get errorUnexpected;

  /// Generic yes value.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get commonYes;

  /// Generic no value.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get commonNo;

  /// Tooltip/snackbar after copying to the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get commonCopied;

  /// Tooltip: expand a tree row.
  ///
  /// In en, this message translates to:
  /// **'Expand'**
  String get commonExpand;

  /// Tooltip: collapse a tree row.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get commonCollapse;

  /// Tooltip/semantics label of the draggable divider next to a side pane.
  ///
  /// In en, this message translates to:
  /// **'Drag to resize, double-click to reset'**
  String get commonResizePane;

  /// Button: expand all tree rows.
  ///
  /// In en, this message translates to:
  /// **'Expand all'**
  String get commonExpandAll;

  /// Button: collapse all tree rows.
  ///
  /// In en, this message translates to:
  /// **'Collapse all'**
  String get commonCollapseAll;

  /// Hint of a filter text field.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get commonFilterHint;

  /// Empty filtered list.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches the filter.'**
  String get commonNothingFound;

  /// Overview card link: open the full list.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get overviewShowAll;

  /// Archives tab title with the number of archive locations.
  ///
  /// In en, this message translates to:
  /// **'Archives ({count})'**
  String archivesTitleCount(String count);

  /// Archives list filter hint.
  ///
  /// In en, this message translates to:
  /// **'Filter by name, path, GAV or SHA-256'**
  String get archivesFilterHint;

  /// Archives list mode: tree by nesting.
  ///
  /// In en, this message translates to:
  /// **'Nested'**
  String get archivesNested;

  /// Archives list mode: flat sortable table.
  ///
  /// In en, this message translates to:
  /// **'Flat'**
  String get archivesFlat;

  /// Archives list: empty after filtering.
  ///
  /// In en, this message translates to:
  /// **'No archive matches the filter.'**
  String get archivesNoMatch;

  /// Archives table column.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archivesColumnArchive;

  /// Archives table column: groupId:artifactId:version.
  ///
  /// In en, this message translates to:
  /// **'Maven GAV'**
  String get archivesColumnGav;

  /// Archives table column.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get archivesColumnFindings;

  /// Label: SHA-256 hash.
  ///
  /// In en, this message translates to:
  /// **'SHA-256'**
  String get archivesColumnSha256;

  /// Archives facet: archive kind.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get archivesFacetType;

  /// Archives facet: class file version.
  ///
  /// In en, this message translates to:
  /// **'Java version'**
  String get archivesFacetJava;

  /// Archives facet: flags.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get archivesFacetStatus;

  /// Archives facet value.
  ///
  /// In en, this message translates to:
  /// **'Java {version}'**
  String archivesJavaVersion(String version);

  /// Archive without class files.
  ///
  /// In en, this message translates to:
  /// **'No classes'**
  String get archivesNoClasses;

  /// Status facet value.
  ///
  /// In en, this message translates to:
  /// **'With diagnostics'**
  String get archivesStatusFindings;

  /// Status facet value: archive occurs more than once.
  ///
  /// In en, this message translates to:
  /// **'Duplicates'**
  String get archivesStatusDuplicates;

  /// Status facet value.
  ///
  /// In en, this message translates to:
  /// **'Extracted'**
  String get archivesStatusExtracted;

  /// Status facet value.
  ///
  /// In en, this message translates to:
  /// **'Signed'**
  String get archivesStatusSigned;

  /// Status facet value.
  ///
  /// In en, this message translates to:
  /// **'Multi-release'**
  String get archivesStatusMultiRelease;

  /// Button: reset all facets.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get archivesClearFilters;

  /// Archive detail tab.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get archiveTabOverview;

  /// Archive detail tab with count.
  ///
  /// In en, this message translates to:
  /// **'Classes ({count})'**
  String archiveTabClasses(int count);

  /// Archive detail tab with count.
  ///
  /// In en, this message translates to:
  /// **'Files ({count})'**
  String archiveTabFiles(int count);

  /// Archive detail tab with count.
  ///
  /// In en, this message translates to:
  /// **'Nested archives ({count})'**
  String archiveTabNested(int count);

  /// Archive detail tab with count.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics ({count})'**
  String archiveTabFindings(int count);

  /// Tag: Automatic-Module-Name from the manifest.
  ///
  /// In en, this message translates to:
  /// **'module {name}'**
  String archiveAutomaticModule(String name);

  /// Tag/label: multi-release jar.
  ///
  /// In en, this message translates to:
  /// **'Multi-release'**
  String get archiveMultiRelease;

  /// Tag/label: jar with signature files.
  ///
  /// In en, this message translates to:
  /// **'Signed'**
  String get archiveSigned;

  /// Tag: the archive occurs in several places.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 location} other{{count} locations}}'**
  String archiveDuplicateCount(int count);

  /// Archive detail: no extraction yet.
  ///
  /// In en, this message translates to:
  /// **'Not extracted'**
  String get archiveNotExtracted;

  /// Number of entries whose CRC32 did not match.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 checksum mismatch} other{{count} checksum mismatches}}'**
  String archiveChecksumMismatches(int count);

  /// All extracted entries matched their checksum.
  ///
  /// In en, this message translates to:
  /// **'CRC32 verified'**
  String get archiveVerified;

  /// Stat card subtitle: number of packages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No packages} =1{1 package} other{{count} packages}}'**
  String archivePackages(int count);

  /// Stat card/label: ZIP entries.
  ///
  /// In en, this message translates to:
  /// **'Entries'**
  String get archiveStatEntries;

  /// Stat card subtitle.
  ///
  /// In en, this message translates to:
  /// **'{size} uncompressed'**
  String archiveUncompressed(String size);

  /// Stat card subtitle: class file major version(s).
  ///
  /// In en, this message translates to:
  /// **'major {major}'**
  String archiveMajor(String major);

  /// Card title: packages by class count.
  ///
  /// In en, this message translates to:
  /// **'Packages'**
  String get archivePackagesTitle;

  /// Packages card: empty.
  ///
  /// In en, this message translates to:
  /// **'No classes.'**
  String get archiveNoPackages;

  /// Number of classes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 class} other{{count} classes}}'**
  String archiveClassCount(int count);

  /// Archive detail tab with count.
  ///
  /// In en, this message translates to:
  /// **'Packages ({count})'**
  String archiveTabPackages(int count);

  /// Packages card: button opening the Packages tab.
  ///
  /// In en, this message translates to:
  /// **'Show all {count}'**
  String archiveShowAllPackages(int count);

  /// Packages tab: column header.
  ///
  /// In en, this message translates to:
  /// **'Package'**
  String get archiveColumnPackage;

  /// Packages card: packages not shown.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String archiveMorePackages(int count);

  /// Tooltip: copy the manifest.
  ///
  /// In en, this message translates to:
  /// **'Copy manifest'**
  String get archiveCopyManifest;

  /// Manifest card: none.
  ///
  /// In en, this message translates to:
  /// **'No manifest.'**
  String get archiveNoManifest;

  /// Card title: hash, Maven metadata, signature.
  ///
  /// In en, this message translates to:
  /// **'Identity'**
  String get archiveIdentity;

  /// Tooltip: copy the hash.
  ///
  /// In en, this message translates to:
  /// **'Copy SHA-256'**
  String get archiveCopySha256;

  /// Tooltip: copy a path.
  ///
  /// In en, this message translates to:
  /// **'Copy path'**
  String get archiveCopyPath;

  /// First breadcrumb segment of the archive drill-down views: opens the archives list.
  ///
  /// In en, this message translates to:
  /// **'All archives'**
  String get archiveBreadcrumbRoot;

  /// Empty value.
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get archiveNone;

  /// Multi-release versions (META-INF/versions/N).
  ///
  /// In en, this message translates to:
  /// **'Yes · Java {releases}'**
  String archiveReleases(String releases);

  /// Card title: where the archive occurs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Location} other{Locations ({count})}}'**
  String archiveLocations(int count);

  /// Card title.
  ///
  /// In en, this message translates to:
  /// **'Extraction'**
  String get archiveExtraction;

  /// Label: extraction folder.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get archiveExtractedTo;

  /// Label: extraction time.
  ///
  /// In en, this message translates to:
  /// **'Extracted'**
  String get archiveExtractedAt;

  /// Extracted file count and bytes.
  ///
  /// In en, this message translates to:
  /// **'{count} files · {size}'**
  String archiveExtractedFiles(String count, String size);

  /// Label: entries not extracted.
  ///
  /// In en, this message translates to:
  /// **'Skipped entries'**
  String get archiveProblems;

  /// Files table column.
  ///
  /// In en, this message translates to:
  /// **'Compressed'**
  String get archiveColumnCompressed;

  /// Files table column: CRC32 checked.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get archiveColumnVerified;

  /// Nested tab: empty.
  ///
  /// In en, this message translates to:
  /// **'This archive contains no other archives.'**
  String get archiveNoNested;

  /// Classes without a package.
  ///
  /// In en, this message translates to:
  /// **'(default package)'**
  String get classViewDefaultPackage;

  /// Tooltip of the button above the class view's package tree that expands, scrolls to and highlights the active class.
  ///
  /// In en, this message translates to:
  /// **'Select opened class'**
  String get classViewTreeLocate;

  /// Package of a multi-release version folder.
  ///
  /// In en, this message translates to:
  /// **'{package} (Java {release})'**
  String classViewReleasePackage(String package, String release);

  /// Class view without an open class.
  ///
  /// In en, this message translates to:
  /// **'Pick a class on the left.'**
  String get classViewPick;

  /// Class view side panel title.
  ///
  /// In en, this message translates to:
  /// **'Class info'**
  String get classViewInfo;

  /// Tooltip: close a class tab.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get classViewCloseTab;

  /// Class tab context menu: close every tab except this one.
  ///
  /// In en, this message translates to:
  /// **'Close others'**
  String get classViewCloseOthers;

  /// Class tab context menu: close the tabs left of this one.
  ///
  /// In en, this message translates to:
  /// **'Close tabs to the left'**
  String get classViewCloseLeft;

  /// Class tab context menu: close the tabs right of this one.
  ///
  /// In en, this message translates to:
  /// **'Close tabs to the right'**
  String get classViewCloseRight;

  /// Class tab context menu: close every class tab.
  ///
  /// In en, this message translates to:
  /// **'Close all'**
  String get classViewCloseAll;

  /// Tooltip of the three-dots menu listing every open class tab when they don't all fit.
  ///
  /// In en, this message translates to:
  /// **'All open classes ({count})'**
  String classViewTabsMenuTooltip(int count);

  /// Class sub-tab: declarations from the class file.
  ///
  /// In en, this message translates to:
  /// **'Outline'**
  String get classViewOutline;

  /// Class sub-tab: decompiled source.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get classViewSource;

  /// Class sub-tab: javap output.
  ///
  /// In en, this message translates to:
  /// **'Bytecode'**
  String get classViewBytecode;

  /// Tooltip of the Source and Bytecode sub-tabs: shortcuts of the code view.
  ///
  /// In en, this message translates to:
  /// **'Find: Ctrl+F · Go to line: Ctrl+G'**
  String get classViewCodeShortcuts;

  /// Sub-tab: hex dump.
  ///
  /// In en, this message translates to:
  /// **'Hex'**
  String get classViewHex;

  /// Source view header: the engine that produced the source.
  ///
  /// In en, this message translates to:
  /// **'Decompiled with Vineflower'**
  String get sourceByVineflower;

  /// Source view header: the CFR fallback produced the source.
  ///
  /// In en, this message translates to:
  /// **'Decompiled with CFR (Vineflower failed)'**
  String get sourceByCfr;

  /// Source view header when a nested class was opened: its top-level class is shown.
  ///
  /// In en, this message translates to:
  /// **'Shown as part of {className}'**
  String sourceNestedNote(String className);

  /// Source view while the class is being decompiled.
  ///
  /// In en, this message translates to:
  /// **'Decompiling…'**
  String get sourceDecompiling;

  /// Source view when Vineflower and CFR both failed.
  ///
  /// In en, this message translates to:
  /// **'This class could not be decompiled'**
  String get sourceFailedTitle;

  /// Source view when both decompilers failed.
  ///
  /// In en, this message translates to:
  /// **'Vineflower and CFR both failed. The outline and hex views still work.'**
  String get sourceFailedMessage;

  /// Button: decompile the class again, ignoring the cached result.
  ///
  /// In en, this message translates to:
  /// **'Decompile again'**
  String get sourceRetry;

  /// Tooltip: copy the decompiled source.
  ///
  /// In en, this message translates to:
  /// **'Copy source'**
  String get sourceCopy;

  /// Tooltip of the link-off icon in the source header: archive not indexed (F5.3).
  ///
  /// In en, this message translates to:
  /// **'Build the index on the overview to make type and member names clickable.'**
  String get sourceLinksNeedIndex;

  /// Title of the menu when a clicked method/field name in the source matches several members.
  ///
  /// In en, this message translates to:
  /// **'Show usages of'**
  String get sourceMemberMenuTitle;

  /// Source step bar: which use of the target is shown.
  ///
  /// In en, this message translates to:
  /// **'Use {index} of {count} · {name}'**
  String sourceUsesPosition(int index, int count, String name);

  /// Source step bar when the view is between uses (it followed a link and came back).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 use} other{{count} uses}} · {name}'**
  String sourceUsesCount(int count, String name);

  /// Source step bar: the decompiled source shows no use of the target.
  ///
  /// In en, this message translates to:
  /// **'No use of {name} found in this source'**
  String sourceUsesNone(String name);

  /// Tooltip: step bar button to the previous use.
  ///
  /// In en, this message translates to:
  /// **'Previous use'**
  String get sourceUsesPrevious;

  /// Tooltip: step bar button to the next use.
  ///
  /// In en, this message translates to:
  /// **'Next use'**
  String get sourceUsesNext;

  /// Tooltip: hides the step bar.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get sourceUsesClose;

  /// Tooltip: expands a Usages row into its uses (lines of the decompiled source).
  ///
  /// In en, this message translates to:
  /// **'Show the individual uses'**
  String get usagesShowUses;

  /// Tooltip: collapses a Usages row.
  ///
  /// In en, this message translates to:
  /// **'Hide the individual uses'**
  String get usagesHideUses;

  /// Expanded Usages row: the decompiled source shows no use.
  ///
  /// In en, this message translates to:
  /// **'No use found in the decompiled source'**
  String get usagesSitesNone;

  /// Expanded Usages row: line number of one use in the decompiled source.
  ///
  /// In en, this message translates to:
  /// **'Line {line}'**
  String usagesSiteLine(int line);

  /// Header of the bytecode view.
  ///
  /// In en, this message translates to:
  /// **'Disassembled with javap -c -p'**
  String get bytecodeByJavap;

  /// Tooltip: copy the javap output.
  ///
  /// In en, this message translates to:
  /// **'Copy bytecode'**
  String get bytecodeCopy;

  /// Progress text of the bytecode view.
  ///
  /// In en, this message translates to:
  /// **'Running javap…'**
  String get bytecodeRunning;

  /// Expandable section with the raw decompiler errors.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get sourceDetails;

  /// Button: pick the Java home folder the decompiler should use.
  ///
  /// In en, this message translates to:
  /// **'Choose Java…'**
  String get sourceChooseJava;

  /// Button: open the settings (Java section).
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get sourceOpenSettings;

  /// Class kind.
  ///
  /// In en, this message translates to:
  /// **'Class'**
  String get classKindClass;

  /// Class kind.
  ///
  /// In en, this message translates to:
  /// **'Interface'**
  String get classKindInterface;

  /// Class kind.
  ///
  /// In en, this message translates to:
  /// **'Annotation'**
  String get classKindAnnotation;

  /// Class kind.
  ///
  /// In en, this message translates to:
  /// **'Enum'**
  String get classKindEnum;

  /// Class kind.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get classKindRecord;

  /// Class kind (module-info).
  ///
  /// In en, this message translates to:
  /// **'Module'**
  String get classKindModule;

  /// Class info label.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get classInfoName;

  /// Class info label.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get classInfoKind;

  /// Class info label: class file version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get classInfoVersion;

  /// Class file version and Java release.
  ///
  /// In en, this message translates to:
  /// **'{version} · Java {java}'**
  String classInfoVersionValue(String version, String java);

  /// Class info label: access flags.
  ///
  /// In en, this message translates to:
  /// **'Access'**
  String get classInfoAccess;

  /// Class info label: super class.
  ///
  /// In en, this message translates to:
  /// **'Extends'**
  String get classInfoExtends;

  /// Class info label: interfaces.
  ///
  /// In en, this message translates to:
  /// **'Implements'**
  String get classInfoImplements;

  /// Class info label: SourceFile attribute.
  ///
  /// In en, this message translates to:
  /// **'Source file'**
  String get classInfoSourceFile;

  /// Class info label: generic signature.
  ///
  /// In en, this message translates to:
  /// **'Signature'**
  String get classInfoSignature;

  /// Class info label.
  ///
  /// In en, this message translates to:
  /// **'Debug info'**
  String get classInfoDebug;

  /// Whether line numbers and local variable tables are present.
  ///
  /// In en, this message translates to:
  /// **'Lines: {lines} · Locals: {locals}'**
  String classInfoDebugValue(String lines, String locals);

  /// Class info label.
  ///
  /// In en, this message translates to:
  /// **'Deprecated'**
  String get classInfoDeprecated;

  /// Class info label: constant pool size.
  ///
  /// In en, this message translates to:
  /// **'Constant pool'**
  String get classInfoConstantPool;

  /// Member list heading.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No fields} =1{1 field} other{{count} fields}}'**
  String classInfoFields(int count);

  /// Member list heading.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No methods} =1{1 method} other{{count} methods}}'**
  String classInfoMethods(int count);

  /// Entry view: text mode.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get entryText;

  /// Tooltip: text mode unavailable.
  ///
  /// In en, this message translates to:
  /// **'This entry is not text.'**
  String get entryNotText;

  /// ZIP method: no compression.
  ///
  /// In en, this message translates to:
  /// **'stored'**
  String get entryStored;

  /// ZIP method with compressed size.
  ///
  /// In en, this message translates to:
  /// **'deflated · {size}'**
  String entryDeflated(String size);

  /// Entry view: large entry cut off.
  ///
  /// In en, this message translates to:
  /// **'Showing the first {shown} of {total}.'**
  String entryTruncated(String shown, String total);

  /// Overview header: builds the cross-reference index (F6).
  ///
  /// In en, this message translates to:
  /// **'Index'**
  String get xrefStart;

  /// Button in views that need the cross-reference index.
  ///
  /// In en, this message translates to:
  /// **'Build index'**
  String get xrefBuild;

  /// Tooltip of the disabled Index button while a job blocks it.
  ///
  /// In en, this message translates to:
  /// **'Not available while a scan or an index run is in progress.'**
  String get xrefBusy;

  /// Tooltip of the disabled Index button before the first scan.
  ///
  /// In en, this message translates to:
  /// **'Scan the inputs first.'**
  String get xrefNotScanned;

  /// Tooltip of the disabled Index button when nothing is pending.
  ///
  /// In en, this message translates to:
  /// **'Every archive is indexed.'**
  String get xrefAllDone;

  /// Title of the running index job card.
  ///
  /// In en, this message translates to:
  /// **'Building the cross-reference index'**
  String get xrefJobTitle;

  /// Progress of a running index job. All values are preformatted.
  ///
  /// In en, this message translates to:
  /// **'{done} / {total} archives · {classes} classes · {elapsed}'**
  String xrefProgress(String done, String total, String classes, String elapsed);

  /// SnackBar after an index run was cancelled.
  ///
  /// In en, this message translates to:
  /// **'Indexing was cancelled. Archives indexed so far are kept.'**
  String get xrefCancelled;

  /// Overview card title of the index state.
  ///
  /// In en, this message translates to:
  /// **'Cross-reference index'**
  String get xrefCardTitle;

  /// Overview index card before anything is indexed.
  ///
  /// In en, this message translates to:
  /// **'Not built yet. Index the archives to see who uses which class, archive dependencies and unresolved references.'**
  String get xrefNoneMessage;

  /// Overview index card: indexed / unique archives (preformatted).
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} archives indexed'**
  String xrefStatus(String done, String total);

  /// Overview index card: size of the index (preformatted).
  ///
  /// In en, this message translates to:
  /// **'{classes} classes · {refs} references · {deps} dependencies'**
  String xrefCounts(String classes, String refs, String deps);

  /// Overview index card: number of unresolved classes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 referenced class was not found in any archive} other{{count} referenced classes were not found in any archive}}'**
  String xrefUnresolvedCount(int count);

  /// Class view sub-tab: used by / uses (F6.2).
  ///
  /// In en, this message translates to:
  /// **'Usages'**
  String get classViewUsages;

  /// Usages tab without an index for the archive.
  ///
  /// In en, this message translates to:
  /// **'This archive is not in the cross-reference index yet. Build the index to see who uses this class.'**
  String get usagesNotIndexed;

  /// Usages tab: label before the class/member picker.
  ///
  /// In en, this message translates to:
  /// **'Usages of'**
  String get usagesOf;

  /// Usages tab picker: entry for the class itself (followed by its name).
  ///
  /// In en, this message translates to:
  /// **'class'**
  String get usagesWholeClass;

  /// Usages tab: how often one class uses the member (shown when more than once).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 use} other{{count} uses}}'**
  String usagesUseCount(int count);

  /// Usages tab: header of the list of referencing classes (preformatted count).
  ///
  /// In en, this message translates to:
  /// **'Used by ({count})'**
  String usagesUsedBy(String count);

  /// Usages tab: header of the list of referenced classes (preformatted count).
  ///
  /// In en, this message translates to:
  /// **'Uses ({count})'**
  String usagesUses(String count);

  /// Usages tab: nobody uses the class/member.
  ///
  /// In en, this message translates to:
  /// **'No indexed class references it.'**
  String get usagesNoneUsedBy;

  /// Usages tab: the class references nothing.
  ///
  /// In en, this message translates to:
  /// **'It references no other classes.'**
  String get usagesNoneUses;

  /// Usages tab: the referenced class belongs to the Java platform.
  ///
  /// In en, this message translates to:
  /// **'JDK'**
  String get usagesPlatform;

  /// Usages tab: the referenced class is in no scanned archive.
  ///
  /// In en, this message translates to:
  /// **'not found'**
  String get usagesUnresolved;

  /// Tooltip of an unresolved class.
  ///
  /// In en, this message translates to:
  /// **'Referenced but not found in any scanned archive.'**
  String get usagesUnresolvedHint;

  /// Archive detail sub-tab: archive dependencies (F6.3).
  ///
  /// In en, this message translates to:
  /// **'Dependencies'**
  String get archiveTabDependencies;

  /// Archive dependencies tab without an index for the archive.
  ///
  /// In en, this message translates to:
  /// **'This archive is not in the cross-reference index yet.'**
  String get archiveDependenciesNotIndexed;

  /// Header: archives this archive depends on.
  ///
  /// In en, this message translates to:
  /// **'Depends on ({count})'**
  String dependenciesDependsOn(int count);

  /// Header: archives that depend on this archive.
  ///
  /// In en, this message translates to:
  /// **'Used by ({count})'**
  String dependenciesUsedBy(int count);

  /// No outgoing dependencies.
  ///
  /// In en, this message translates to:
  /// **'Depends on no other scanned archive.'**
  String get dependenciesNoneDependsOn;

  /// No incoming dependencies.
  ///
  /// In en, this message translates to:
  /// **'No scanned archive depends on it.'**
  String get dependenciesNoneUsedBy;

  /// References and distinct classes of a dependency (preformatted).
  ///
  /// In en, this message translates to:
  /// **'{refs} refs · {classes} classes'**
  String dependenciesRefs(String refs, String classes);

  /// Dependency views: switch to the graph (default).
  ///
  /// In en, this message translates to:
  /// **'Graph'**
  String get dependencyViewGraph;

  /// Dependency views: switch to the lists.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get dependencyViewList;

  /// Graph node standing for the nodes that don't fit; opens the list view.
  ///
  /// In en, this message translates to:
  /// **'+{count} more – show list'**
  String dependencyGraphMore(int count);

  /// Graph node summarizing the referenced Java platform classes.
  ///
  /// In en, this message translates to:
  /// **'JDK · {count} classes'**
  String dependencyGraphPlatform(int count);

  /// Graph node summarizing the classes referenced but found nowhere; opens the list view.
  ///
  /// In en, this message translates to:
  /// **'Unresolved · {count} classes'**
  String dependencyGraphUnresolved(int count);

  /// Graph focus node of an archive: its class count (preformatted).
  ///
  /// In en, this message translates to:
  /// **'{count} classes'**
  String dependencyGraphClasses(String count);

  /// Card title: classes referenced but found nowhere (F6.4).
  ///
  /// In en, this message translates to:
  /// **'Unresolved references ({count})'**
  String unresolvedTitle(int count);

  /// Card title while loading.
  ///
  /// In en, this message translates to:
  /// **'Unresolved references'**
  String get unresolvedTitlePlain;

  /// Explanation in the unresolved references card.
  ///
  /// In en, this message translates to:
  /// **'Referenced but not found in any scanned archive (JDK classes excluded).'**
  String get unresolvedHint;

  /// Unresolved references card: nothing unresolved.
  ///
  /// In en, this message translates to:
  /// **'Every referenced class was found.'**
  String get unresolvedNone;

  /// References to an unresolved class (preformatted).
  ///
  /// In en, this message translates to:
  /// **'{refs} refs'**
  String unresolvedRefs(String refs);

  /// References to an unresolved class and the number of referencing archives.
  ///
  /// In en, this message translates to:
  /// **'{refs} refs · {archives, plural, =1{1 archive} other{{archives} archives}}'**
  String unresolvedRefsInArchives(String refs, int archives);

  /// Expands the unresolved references list.
  ///
  /// In en, this message translates to:
  /// **'Show {count} more'**
  String unresolvedMore(int count);

  /// Closes a dialog or panel.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// Search Everywhere tab: every kind of hit.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get searchTabAll;

  /// Search Everywhere tab and section: classes.
  ///
  /// In en, this message translates to:
  /// **'Classes'**
  String get searchTabClasses;

  /// Search Everywhere tab and section: fields and methods.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get searchTabMembers;

  /// Search Everywhere tab and section: files (Go to File).
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get searchTabFiles;

  /// Search Everywhere tab and section: archives.
  ///
  /// In en, this message translates to:
  /// **'Archives'**
  String get searchTabArchives;

  /// Hint of the Search Everywhere field.
  ///
  /// In en, this message translates to:
  /// **'Type a class, member, file or archive name (* wildcard, StrUt = StringUtils, Foo:42)'**
  String get searchEverywhereHint;

  /// Hint of the Search Everywhere field on the Files tab (Go to File).
  ///
  /// In en, this message translates to:
  /// **'Type a file name or path (* wildcard, config/*.xml, Foo.java:42)'**
  String get searchGoToFileHint;

  /// Search Everywhere without a query.
  ///
  /// In en, this message translates to:
  /// **'Start typing to search the whole workspace.'**
  String get searchEverywhereEmpty;

  /// Keyboard help at the bottom of Search Everywhere.
  ///
  /// In en, this message translates to:
  /// **'↑↓ select · Enter open · Tab next tab · Esc close · Ctrl+Shift+F all · Ctrl+Shift+N files'**
  String get searchEverywhereFooter;

  /// A search found nothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing found.'**
  String get searchNothingFound;

  /// Search Everywhere while nothing is indexed.
  ///
  /// In en, this message translates to:
  /// **'Classes, members and files are searchable once the workspace is indexed (Overview → Index). Archives can be found already.'**
  String get searchNeedsIndex;

  /// The regex option is on and the query is not a valid regular expression.
  ///
  /// In en, this message translates to:
  /// **'Invalid regular expression'**
  String get searchInvalidRegex;

  /// Tooltip of the match-case toggle (Aa).
  ///
  /// In en, this message translates to:
  /// **'Match case'**
  String get searchMatchCase;

  /// Tooltip of the whole-words toggle (W).
  ///
  /// In en, this message translates to:
  /// **'Whole words'**
  String get searchWholeWords;

  /// Tooltip of the regex toggle (.*).
  ///
  /// In en, this message translates to:
  /// **'Regular expression (otherwise * matches anything)'**
  String get searchRegex;

  /// Search Everywhere tab: full-text search in file contents.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get searchTabText;

  /// Hint of the Search Everywhere field on the Text tab.
  ///
  /// In en, this message translates to:
  /// **'Type the text to find in sources and files (* wildcard)'**
  String get searchTextHint;

  /// Text tab of Search Everywhere without a query.
  ///
  /// In en, this message translates to:
  /// **'Searches decompiled sources, text files (XML, properties, manifests, …) and the string constants of classes not decompiled yet.'**
  String get searchTextEmpty;

  /// Text tab of Search Everywhere while nothing is indexed.
  ///
  /// In en, this message translates to:
  /// **'File contents are searchable once the workspace is indexed (Overview → Index).'**
  String get searchTextNeedsIndex;

  /// Text search result summary.
  ///
  /// In en, this message translates to:
  /// **'{matches, plural, =1{1 match} other{{matches} matches}} in {files, plural, =1{1 file} other{{files} files}}'**
  String searchTextSummary(int matches, int files);

  /// Text search progress.
  ///
  /// In en, this message translates to:
  /// **'Searching… {searched} / {total} files'**
  String searchTextProgress(int searched, int total);

  /// Text search note: the match limit was reached.
  ///
  /// In en, this message translates to:
  /// **'stopped after {count} matches'**
  String searchTextTruncated(String count);

  /// Text search note: archives of the scope that aren't searched.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 archive is} other{{count} archives are}} not indexed yet (Overview → Index)'**
  String searchTextNotIndexed(int count);

  /// Text search note: class files without a decompiled source.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 class is} other{{count} classes are}} not decompiled: only their string constants and member names were searched (decompile them to search their source)'**
  String searchTextConstantsNote(int count);

  /// A text search hit in a class not decompiled (its string constants and member names).
  ///
  /// In en, this message translates to:
  /// **'constants only'**
  String get searchTextConstantsOnly;

  /// Hint of the find bar of a code / text view.
  ///
  /// In en, this message translates to:
  /// **'Find in this file'**
  String get findHint;

  /// Find bar: the query matches nothing.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get findNoMatches;

  /// Find bar: which match is current.
  ///
  /// In en, this message translates to:
  /// **'{index} / {count}'**
  String findPosition(int index, int count);

  /// Find bar: previous match.
  ///
  /// In en, this message translates to:
  /// **'Previous match (Shift+F3)'**
  String get findPrevious;

  /// Find bar: next match.
  ///
  /// In en, this message translates to:
  /// **'Next match (F3)'**
  String get findNext;

  /// Find bar: close.
  ///
  /// In en, this message translates to:
  /// **'Close (Esc)'**
  String get findClose;

  /// Hint of the go-to-line bar (Ctrl+G) of a code view.
  ///
  /// In en, this message translates to:
  /// **'Go to line (1–{count})'**
  String goToLineHint(int count);

  /// Go-to-line bar: Enter was pressed with an empty field.
  ///
  /// In en, this message translates to:
  /// **'Enter a line number'**
  String get goToLineInvalid;

  /// Go-to-line bar: jump to the entered line.
  ///
  /// In en, this message translates to:
  /// **'Go'**
  String get goToLineGo;

  /// Archive detail button: Search Everywhere limited to this archive.
  ///
  /// In en, this message translates to:
  /// **'Search in archive'**
  String get archiveFindInArchive;

  /// Tooltip of the Find in archive button.
  ///
  /// In en, this message translates to:
  /// **'Search the classes, members and files of this archive'**
  String get archiveFindInArchiveTooltip;

  /// Search Everywhere: label of the file mask filter.
  ///
  /// In en, this message translates to:
  /// **'File mask'**
  String get searchFilterMask;

  /// Search Everywhere: hint of the file mask filter.
  ///
  /// In en, this message translates to:
  /// **'*.java, *.xml, !*Test*'**
  String get searchFilterMaskHint;

  /// Search Everywhere: hint of the search field of the archive picker.
  ///
  /// In en, this message translates to:
  /// **'Type to find an archive by name or path'**
  String get searchFilterArchiveHint;

  /// Search Everywhere: archive filter entry that searches every archive.
  ///
  /// In en, this message translates to:
  /// **'All archives'**
  String get searchFilterAllArchives;

  /// Search Everywhere: label of the archive filter.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get searchFilterArchive;

  /// Search Everywhere: also search the archives nested in the chosen one.
  ///
  /// In en, this message translates to:
  /// **'Include nested archives'**
  String get searchFilterNested;

  /// Search Everywhere: button that resets the mask and archive filters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get searchFilterClear;

  /// Search Everywhere: tooltip of the history icon next to the search field.
  ///
  /// In en, this message translates to:
  /// **'Recent searches (Alt+↓)'**
  String get searchHistoryTooltip;

  /// Search Everywhere: last item of the recent searches menu.
  ///
  /// In en, this message translates to:
  /// **'Clear recent searches'**
  String get searchHistoryClear;

  /// Search Everywhere footer: button that keeps the results in a panel below the pages.
  ///
  /// In en, this message translates to:
  /// **'Pin results'**
  String get searchPin;

  /// Search Everywhere footer: tooltip of the pin button.
  ///
  /// In en, this message translates to:
  /// **'Keep these results in a panel while you browse (Ctrl+Enter)'**
  String get searchPinTooltip;

  /// Pinned search results panel: title.
  ///
  /// In en, this message translates to:
  /// **'Search results'**
  String get searchResultsTitle;

  /// Pinned search results panel: number of hits.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 result} other{{count} results}}'**
  String searchResultsCount(int count);

  /// Pinned search results panel: tooltip of the close button.
  ///
  /// In en, this message translates to:
  /// **'Close search results'**
  String get searchResultsClose;

  /// Pinned search results panel: tooltip of the button that opens the find bar.
  ///
  /// In en, this message translates to:
  /// **'Find in results (Ctrl+F)'**
  String get searchResultsFind;

  /// Main-window tab: chains of class references between two classes (F12).
  ///
  /// In en, this message translates to:
  /// **'Connections'**
  String get dashboardTabConnections;

  /// Connections tab: label of the first class picker.
  ///
  /// In en, this message translates to:
  /// **'Class A'**
  String get connectionsClassA;

  /// Connections tab: label of the second class picker.
  ///
  /// In en, this message translates to:
  /// **'Class B'**
  String get connectionsClassB;

  /// Connections tab: class picker without a class.
  ///
  /// In en, this message translates to:
  /// **'Choose a class…'**
  String get connectionsPickClass;

  /// Connections tab: tooltip of the swap button.
  ///
  /// In en, this message translates to:
  /// **'Swap class A and class B'**
  String get connectionsSwap;

  /// Connections tab: label of the red-flag menu button without flagged classes.
  ///
  /// In en, this message translates to:
  /// **'Flagged classes'**
  String get connectionsFlags;

  /// Connections tab: label of the red-flag menu button.
  ///
  /// In en, this message translates to:
  /// **'Flagged classes: {count}'**
  String connectionsFlagsCount(int count);

  /// Connections tab: tooltip of the red-flag menu button.
  ///
  /// In en, this message translates to:
  /// **'Chains through flagged classes are not shown'**
  String get connectionsFlagsTooltip;

  /// Connections tab: red-flag menu without flagged classes.
  ///
  /// In en, this message translates to:
  /// **'No flagged classes'**
  String get connectionsFlagsNone;

  /// Connections tab: red-flag menu item that opens the class picker.
  ///
  /// In en, this message translates to:
  /// **'Flag a class…'**
  String get connectionsFlagAdd;

  /// Connections tab: red-flag menu item that removes every flag.
  ///
  /// In en, this message translates to:
  /// **'Unflag all'**
  String get connectionsFlagClear;

  /// Connections tab: tooltip of a class's flag button.
  ///
  /// In en, this message translates to:
  /// **'Flag this class (hides the chains through it)'**
  String get connectionsFlag;

  /// Connections tab: semantic label of a red-flag menu row's close icon.
  ///
  /// In en, this message translates to:
  /// **'Unflag this class'**
  String get connectionsUnflag;

  /// Connections tab: second tooltip line of a class in the chain list.
  ///
  /// In en, this message translates to:
  /// **'Right-click to flag'**
  String get connectionsFlagHint;

  /// Connections tab: title of the class picker for a red flag.
  ///
  /// In en, this message translates to:
  /// **'Choose a class to flag'**
  String get connectionsPickFlagTitle;

  /// Connections tab: chains not shown because they run through flagged classes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 chain through flagged classes hidden} other{{count} chains through flagged classes hidden}}'**
  String connectionsHiddenCount(int count);

  /// Connections tab: label of the maximum chain length.
  ///
  /// In en, this message translates to:
  /// **'Max hops'**
  String get connectionsMaxHops;

  /// Connections tab: start the search.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get connectionsFind;

  /// Connections tab: stop a running search.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get connectionsCancel;

  /// Connections tab: a search is running.
  ///
  /// In en, this message translates to:
  /// **'Searching for chains…'**
  String get connectionsSearching;

  /// Connections tab: empty state before the first search.
  ///
  /// In en, this message translates to:
  /// **'Find connections between two classes'**
  String get connectionsIntroTitle;

  /// Connections tab: explanation and limits of the search.
  ///
  /// In en, this message translates to:
  /// **'Choose two classes (from any archives) to list every chain of class references from A to B; the swap button shows B to A. Explicit references from the bytecode and implicit links (generic type arguments, reflection strings, configuration files, implementations of an interface) count; the Connection types menu chooses which.'**
  String get connectionsIntroMessage;

  /// Connections tab: nothing indexed yet.
  ///
  /// In en, this message translates to:
  /// **'The connection finder needs the index'**
  String get connectionsNeedIndexTitle;

  /// Connections tab: nothing indexed yet.
  ///
  /// In en, this message translates to:
  /// **'Build the cross-reference index to search for chains of class references.'**
  String get connectionsNeedIndexMessage;

  /// Connections tab: the search found no chain.
  ///
  /// In en, this message translates to:
  /// **'No connection found'**
  String get connectionsNoneTitle;

  /// Connections tab: the search found no chain.
  ///
  /// In en, this message translates to:
  /// **'No chain of at most {hops} hops leads from {from} to {to}. Try more hops or more connection types, or swap the classes.'**
  String connectionsNoneMessage(String from, String to, int hops);

  /// Connections tab: every chain found runs through a red-flagged class.
  ///
  /// In en, this message translates to:
  /// **'Every chain from {from} to {to} runs through a flagged class.'**
  String connectionsAllHidden(String from, String to);

  /// Connections tab: chains of the direction not shown (B → A).
  ///
  /// In en, this message translates to:
  /// **'{from} → {to}: {count, plural, =0{no chains} =1{1 chain} other{{count} chains}}'**
  String connectionsOtherDirection(String from, String to, int count);

  /// Connections tab: button that swaps the classes to show the other direction.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get connectionsShowOther;

  /// Connections tab: view switch, the chains from class A to class B.
  ///
  /// In en, this message translates to:
  /// **'Chains'**
  String get connectionsViewChains;

  /// Connections tab: view switch, classes using both or used by both.
  ///
  /// In en, this message translates to:
  /// **'Meeting points'**
  String get connectionsViewMeetings;

  /// Connections tab: heading of the meeting points.
  ///
  /// In en, this message translates to:
  /// **'Meeting points of {a} and {b}'**
  String connectionsMeetingsTitle(String a, String b);

  /// Connections tab: number of meeting points of each kind.
  ///
  /// In en, this message translates to:
  /// **'{users, plural, =1{1 common user} other{{users} common users}} · {dependencies, plural, =1{1 common dependency} other{{dependencies} common dependencies}}'**
  String connectionsMeetingsSummary(int users, int dependencies);

  /// Connections tab: the meeting-point search found nothing.
  ///
  /// In en, this message translates to:
  /// **'No meeting point found'**
  String get connectionsMeetingsNoneTitle;

  /// Connections tab: the meeting-point search found nothing.
  ///
  /// In en, this message translates to:
  /// **'No class links to both {a} and {b}, and they link to no class in common, within {hops} hops on each side. Chains through flagged classes are left out.'**
  String connectionsMeetingsNoneMessage(String a, String b, int hops);

  /// Connections tab: the meeting points were cut off.
  ///
  /// In en, this message translates to:
  /// **'There are more meeting points; only the first {count} of each kind are shown. Lower Max hops to narrow the result.'**
  String connectionsMeetingsTruncated(int count);

  /// Connections tab: heading of the classes that link to both classes.
  ///
  /// In en, this message translates to:
  /// **'Common users ({count}): link to both'**
  String connectionsCommonUsers(int count);

  /// Connections tab: heading of the classes both classes link to.
  ///
  /// In en, this message translates to:
  /// **'Common dependencies ({count}): both link to them'**
  String connectionsCommonDependencies(int count);

  /// Connections tab: hops of a meeting point's two chains.
  ///
  /// In en, this message translates to:
  /// **'{first} + {second} hops'**
  String connectionsMeetingHops(int first, int second);

  /// Connections tab: the start class's archive is not indexed.
  ///
  /// In en, this message translates to:
  /// **'Class A is not in the index. Run Index to add its archive.'**
  String get connectionsFromNotIndexed;

  /// Connections tab: the target class's archive is not indexed.
  ///
  /// In en, this message translates to:
  /// **'Class B is not in the index. Run Index to add its archive.'**
  String get connectionsToNotIndexed;

  /// Connections tab: start and target are the same class.
  ///
  /// In en, this message translates to:
  /// **'Class A and class B are the same class (nested classes count as their outer class).'**
  String get connectionsSameClass;

  /// Connections tab: number of chains found and the shortest length.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 chain} other{{count} chains}} · shortest {hops, plural, =1{1 hop} other{{hops} hops}}'**
  String connectionsSummary(int count, int hops);

  /// Connections tab: the result was cut off.
  ///
  /// In en, this message translates to:
  /// **'More chains exist; only the first {count} are shown. Lower Max hops to narrow the result.'**
  String connectionsTruncated(int count);

  /// Connections tab: length of one chain.
  ///
  /// In en, this message translates to:
  /// **'{hops, plural, =1{1 hop} other{{hops} hops}}'**
  String connectionsHops(int hops);

  /// Connections tab: tooltip of the expand button of a chain.
  ///
  /// In en, this message translates to:
  /// **'Show the hops of this chain'**
  String get connectionsShowChain;

  /// Connections tab: tooltip of the collapse button of a chain.
  ///
  /// In en, this message translates to:
  /// **'Hide the hops'**
  String get connectionsHideChain;

  /// Connections tab: label of the connection-type filter button.
  ///
  /// In en, this message translates to:
  /// **'Connection types'**
  String get connectionsTypes;

  /// Connections tab: the filter button when every connection type is selected.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get connectionsTypesAll;

  /// Connections tab: the filter button when some connection types are selected.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total}'**
  String connectionsTypesCount(int count, int total);

  /// Connections tab: group of connection types visible in the bytecode.
  ///
  /// In en, this message translates to:
  /// **'Explicit (bytecode)'**
  String get connectionsTypesExplicit;

  /// Connections tab: group of connection types not visible as references.
  ///
  /// In en, this message translates to:
  /// **'Implicit'**
  String get connectionsTypesImplicit;

  /// Connections tab: selects every connection type.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get connectionsTypesSelectAll;

  /// Connection type: extends / implements.
  ///
  /// In en, this message translates to:
  /// **'Inheritance'**
  String get connectionTypeInheritance;

  /// Connection type: annotation types.
  ///
  /// In en, this message translates to:
  /// **'Annotation'**
  String get connectionTypeAnnotation;

  /// Connection type: any other reference to a class.
  ///
  /// In en, this message translates to:
  /// **'Type use'**
  String get connectionTypeTypeUse;

  /// Connection type: field access.
  ///
  /// In en, this message translates to:
  /// **'Field access'**
  String get connectionTypeField;

  /// Connection type: method call.
  ///
  /// In en, this message translates to:
  /// **'Method call'**
  String get connectionTypeMethod;

  /// Connection type: a type named only in a generic signature.
  ///
  /// In en, this message translates to:
  /// **'Generic type argument'**
  String get connectionTypeGeneric;

  /// Connection type: a string constant naming the class.
  ///
  /// In en, this message translates to:
  /// **'Reflection string'**
  String get connectionTypeReflection;

  /// Connection type: META-INF/services, ejb-jar.xml, Spring XML.
  ///
  /// In en, this message translates to:
  /// **'Configuration file'**
  String get connectionTypeConfiguration;

  /// Connection type: from a supertype to an implementation.
  ///
  /// In en, this message translates to:
  /// **'Possible dispatch'**
  String get connectionTypeDispatch;

  /// Connections tab: supertypes that got no dispatch hops.
  ///
  /// In en, this message translates to:
  /// **'No dispatch hops from {names}: more than {limit} direct subtypes.'**
  String connectionsDispatchSkipped(String names, int limit);

  /// Connections tab: heading of the uses of a hop in a class source.
  ///
  /// In en, this message translates to:
  /// **'Uses in {name}'**
  String connectionsHopSourceOf(String name);

  /// Connections tab: heading of the configuration-file lines of a hop.
  ///
  /// In en, this message translates to:
  /// **'Configuration files'**
  String get connectionsHopConfigFiles;

  /// Connections tab: line of a configuration file that makes a hop.
  ///
  /// In en, this message translates to:
  /// **'Line {line}'**
  String connectionsConfigLine(int line);

  /// Connections tab: title of the class picker for the start class.
  ///
  /// In en, this message translates to:
  /// **'Choose class A'**
  String get connectionsPickClassATitle;

  /// Connections tab: title of the class picker for the target class.
  ///
  /// In en, this message translates to:
  /// **'Choose class B'**
  String get connectionsPickClassBTitle;

  /// Hint of the search field when Search Everywhere picks a class.
  ///
  /// In en, this message translates to:
  /// **'Type a class name (* wildcard, StrUt = StringUtils)'**
  String get searchPickClassHint;

  /// Keyboard help at the bottom of Search Everywhere when it picks a class.
  ///
  /// In en, this message translates to:
  /// **'↑↓ select · Enter choose · Esc cancel'**
  String get searchPickClassFooter;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
