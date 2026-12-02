// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'SeclousJDecompiler';

  @override
  String get commonSettings => 'Einstellungen';

  @override
  String get commonDismiss => 'Schließen';

  @override
  String get commonDetails => 'Details';

  @override
  String get commonRetry => 'Erneut versuchen';

  @override
  String get dashboardEmptyTitle => 'Kein Arbeitsbereich geöffnet';

  @override
  String get dashboardEmptyMessage => 'Öffne oder erstelle einen Arbeitsbereich, um Java-Archive zu analysieren.';

  @override
  String get dashboardTabOverview => 'Übersicht';

  @override
  String get dashboardTabArchives => 'Archive';

  @override
  String get dashboardTabClasses => 'Klassen';

  @override
  String get dashboardTabDependencies => 'Abhängigkeiten';

  @override
  String get dashboardTabFindings => 'Befunde';

  @override
  String get dashboardWorkspaceNone => 'Kein Arbeitsbereich';

  @override
  String get dashboardWorkspaceSwitcherTooltip => 'Arbeitsbereich wechseln';

  @override
  String get dashboardSearchHint => 'Suchen…';

  @override
  String get dashboardSearchShortcut => 'Strg+F';

  @override
  String get dashboardSearchUnavailable => 'Öffne einen Arbeitsbereich, um zu suchen.';

  @override
  String get dashboardSettingsTooltip => 'Einstellungen (Strg+,)';

  @override
  String get dashboardStatusNoWorkspace => 'Kein Arbeitsbereich geöffnet';

  @override
  String get dashboardStatusOffline => 'Offline';

  @override
  String get settingsThemeLabel => 'Darstellung';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Hell';

  @override
  String get settingsThemeDark => 'Dunkel';

  @override
  String get settingsLanguageLabel => 'Sprache';

  @override
  String get settingsLanguageSystem => 'System';

  @override
  String errorArchiveCorrupt(String path) {
    return 'Das Archiv $path ist beschädigt oder unvollständig.';
  }

  @override
  String errorUnsupportedArchive(String path) {
    return 'Die Datei $path verwendet ein nicht unterstütztes Archivformat.';
  }

  @override
  String errorPathTraversalRejected(String entry) {
    return 'Der Eintrag $entry wurde übersprungen, weil er aus seinem Archiv hinauszeigt.';
  }

  @override
  String errorNestingTooDeep(String path, int maxDepth) {
    return '$path ist tiefer als $maxDepth Ebenen verschachtelt und wurde übersprungen.';
  }

  @override
  String get errorJavaNotFound =>
      'Keine Java-Laufzeitumgebung gefunden. Zum Dekompilieren wird Java 17 oder neuer benötigt.';

  @override
  String errorJavaTooOld(int found, int required) {
    return 'Java $found wurde gefunden, zum Dekompilieren wird aber Java $required oder neuer benötigt.';
  }

  @override
  String errorDecompilerFailed(String className) {
    return '$className konnte nicht dekompiliert werden.';
  }

  @override
  String errorDecompilerTimeout(String className, int seconds) {
    return 'Das Dekompilieren von $className dauerte länger als $seconds Sekunden und wurde abgebrochen.';
  }

  @override
  String errorWorkspaceLocked(String path) {
    return 'Der Arbeitsbereich $path ist bereits in einem anderen Fenster geöffnet.';
  }

  @override
  String errorWorkspaceSchemaMismatch(int found, int expected) {
    return 'Dieser Arbeitsbereich wurde mit einer inkompatiblen Version erstellt (Format $found, erwartet $expected).';
  }

  @override
  String get errorStorageFull => 'Es ist nicht genügend freier Speicherplatz vorhanden.';

  @override
  String errorPermissionDenied(String path) {
    return 'Der Zugriff auf $path wurde verweigert.';
  }

  @override
  String get errorUnexpected => 'Ein unerwarteter Fehler ist aufgetreten.';
}
