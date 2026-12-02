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

  /// Application name, shown in the window title and app bar.
  ///
  /// In en, this message translates to:
  /// **'SeclousJDecompiler'**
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

  /// Main-window tab: workspace-wide class search.
  ///
  /// In en, this message translates to:
  /// **'Classes'**
  String get dashboardTabClasses;

  /// Main-window tab: dependencies between archives.
  ///
  /// In en, this message translates to:
  /// **'Dependencies'**
  String get dashboardTabDependencies;

  /// Main-window tab: problems found while scanning/decompiling.
  ///
  /// In en, this message translates to:
  /// **'Findings'**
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
  /// **'Ctrl+F'**
  String get dashboardSearchShortcut;

  /// Tooltip of the disabled global search field.
  ///
  /// In en, this message translates to:
  /// **'Open a workspace to search.'**
  String get dashboardSearchUnavailable;

  /// Tooltip of the settings button in the top bar, incl. shortcut.
  ///
  /// In en, this message translates to:
  /// **'Settings (Ctrl+,)'**
  String get dashboardSettingsTooltip;

  /// Status bar text when no workspace is open.
  ///
  /// In en, this message translates to:
  /// **'No workspace open'**
  String get dashboardStatusNoWorkspace;

  /// Status bar indicator: the app never uses the network.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get dashboardStatusOffline;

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
