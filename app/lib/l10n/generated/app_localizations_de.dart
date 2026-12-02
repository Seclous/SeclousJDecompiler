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
  String get commonCancel => 'Abbrechen';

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
  String get dashboardSearchNotIndexed => 'Die Suche ist verfügbar, sobald der Arbeitsbereich gescannt wurde.';

  @override
  String get dashboardNotScannedTitle => 'Noch nichts anzuzeigen';

  @override
  String get dashboardNotScannedMessage =>
      'Diese Ansicht füllt sich, sobald die Eingaben des Arbeitsbereichs gescannt wurden.';

  @override
  String get workspaceNew => 'Neuer Arbeitsbereich…';

  @override
  String get workspaceOpen => 'Arbeitsbereich öffnen…';

  @override
  String get workspaceClose => 'Arbeitsbereich schließen';

  @override
  String get workspaceRecentTitle => 'Zuletzt verwendete Arbeitsbereiche';

  @override
  String get workspaceRecentForget => 'Aus der Liste entfernen';

  @override
  String get workspaceAddFiles => 'Dateien hinzufügen…';

  @override
  String get workspaceAddFolder => 'Ordner hinzufügen…';

  @override
  String get workspaceAddInputs => 'Eingaben hinzufügen';

  @override
  String get workspaceInputsTitle => 'Eingaben';

  @override
  String get workspaceInputsEmpty =>
      'Noch keine Eingaben. Füge die Dateien und Ordner hinzu, die du analysieren möchtest.';

  @override
  String get workspaceInputKindFile => 'Datei';

  @override
  String get workspaceInputKindDirectory => 'Ordner';

  @override
  String workspaceSummary(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Eingaben',
      one: '1 Eingabe',
      zero: 'Keine Eingaben',
    );
    return '$_temp0 · erstellt am $date';
  }

  @override
  String get dashboardTabUnavailableMessage => 'Diese Ansicht ist noch nicht verfügbar.';

  @override
  String get scanStart => 'Scannen';

  @override
  String get scanRescan => 'Erneut scannen';

  @override
  String get scanNoInputs => 'Fügen Sie Eingaben hinzu, um zu scannen.';

  @override
  String get scanJobTitle => 'Scan';

  @override
  String get scanCancelling => 'Wird abgebrochen…';

  @override
  String scanDiscovering(String count) {
    return 'Suche Dateien… $count gefunden';
  }

  @override
  String scanProgress(String done, String total, String archives, String elapsed) {
    return '$done / $total Dateien · $archives Archive · $elapsed';
  }

  @override
  String get scanCancelled => 'Der Scan wurde abgebrochen. Die bisherigen Ergebnisse bleiben unverändert.';

  @override
  String get scanNotScannedTitle => 'Noch nicht gescannt';

  @override
  String get scanNotScannedMessage =>
      'Scannen Sie die Eingaben, um Archive, verschachtelte Archive und Klassen zu finden. Eingaben werden nur gelesen, nie verändert.';

  @override
  String get extractStart => 'Entpacken';

  @override
  String get extractNotScanned => 'Scannen Sie die Eingaben vor dem Entpacken.';

  @override
  String get extractAllDone => 'Alle Archive sind entpackt.';

  @override
  String get extractJobTitle => 'Entpacken';

  @override
  String extractProgress(String done, String total, String files, String size, String elapsed) {
    return '$done / $total Archive · $files Dateien · $size · $elapsed';
  }

  @override
  String get extractCancelled => 'Das Entpacken wurde abgebrochen. Bereits entpackte Archive bleiben erhalten.';

  @override
  String get extractionCardTitle => 'Entpacken';

  @override
  String get extractionNoneMessage =>
      'Entpacken Sie die Archive, um ihren Inhalt zu sehen. Jeder Eintrag wird Byte für Byte in den Arbeitsbereich geschrieben und per CRC32 geprüft; die Eingaben werden nie verändert.';

  @override
  String extractionStatus(String extracted, String total) {
    return '$extracted von $total eindeutigen Archiven entpackt';
  }

  @override
  String extractionFiles(String files, String size) {
    return '$files Dateien · $size';
  }

  @override
  String extractionProblems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge wurden übersprungen oder haben die Prüfung nicht bestanden (siehe Befunde)',
      one: '1 Eintrag wurde übersprungen oder hat die Prüfung nicht bestanden (siehe Befunde)',
    );
    return '$_temp0';
  }

  @override
  String get extractionFolder => 'Ordner';

  @override
  String overviewLastScan(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Eingaben',
      one: '1 Eingabe',
      zero: 'Keine Eingaben',
    );
    return '$_temp0 · letzter Scan $date';
  }

  @override
  String get overviewStatArchives => 'Archive';

  @override
  String overviewStatArchivesUnique(String count) {
    return '$count eindeutig (SHA-256)';
  }

  @override
  String get overviewStatClasses => 'Klassen';

  @override
  String overviewStatClassesVersions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Java-Versionen',
      one: '1 Java-Version',
      zero: 'Keine Java-Versionen',
    );
    return '$_temp0';
  }

  @override
  String get overviewStatNesting => 'Max. Verschachtelung';

  @override
  String overviewStatNestingLimit(int limit) {
    return 'Grenze $limit';
  }

  @override
  String get overviewStatFindings => 'Befunde';

  @override
  String overviewStatFindingsSplit(String errors, String warnings) {
    return 'Fehler: $errors · Warnungen: $warnings';
  }

  @override
  String get overviewLargestArchives => 'Größte Archive';

  @override
  String get overviewColumnArchive => 'Archiv';

  @override
  String get overviewColumnClasses => 'Klassen';

  @override
  String get overviewColumnJava => 'Java';

  @override
  String get overviewColumnSize => 'Größe';

  @override
  String get overviewColumnLocations => 'Fundorte';

  @override
  String get overviewNoArchives => 'Keine Archive gefunden.';

  @override
  String get overviewJavaVersions => 'Klassen nach Java-Version';

  @override
  String overviewJavaVersionBar(String version, String count) {
    return 'Java $version: $count Klassen';
  }

  @override
  String get overviewNoClasses => 'Keine Klassen gefunden.';

  @override
  String get overviewLatestFindings => 'Neueste Befunde';

  @override
  String get overviewNoFindings => 'Keine Befunde.';

  @override
  String get findingSeverityError => 'Fehler';

  @override
  String get findingSeverityWarning => 'Warnung';

  @override
  String get createWorkspaceTitle => 'Neuer Arbeitsbereich';

  @override
  String get createWorkspaceDirectoryLabel => 'Verzeichnis';

  @override
  String get createWorkspaceDirectoryHelp =>
      'Ein leerer oder neuer Ordner. Er enthält die entpackten Dateien, dekompilierten Quellen und die Datenbank.';

  @override
  String get createWorkspaceDirectoryNone => 'Kein Verzeichnis gewählt';

  @override
  String get createWorkspaceBrowse => 'Durchsuchen…';

  @override
  String get createWorkspaceNameLabel => 'Name';

  @override
  String get createWorkspaceInputsHelp =>
      'Zu analysierende Dateien und Ordner. Sie werden nur gelesen, nie verändert. Weitere kannst du später hinzufügen.';

  @override
  String get createWorkspaceRemoveInput => 'Eingabe entfernen';

  @override
  String get createWorkspaceCreate => 'Erstellen';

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
  String errorChecksumMismatch(String path) {
    return '$path stimmt nicht mit seiner Prüfsumme überein. Der Eintrag wurde genau wie gespeichert entpackt, das Archiv ist aber vermutlich beschädigt.';
  }

  @override
  String errorArchiveChanged(String path) {
    return '$path hat sich seit dem letzten Scan geändert und wurde nicht entpackt. Scannen Sie erneut, um den neuen Inhalt zu übernehmen.';
  }

  @override
  String errorEntryWriteFailed(String path) {
    return '$path konnte nicht in den Arbeitsbereich geschrieben werden.';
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
  String errorWorkspaceNotFound(String path) {
    return '$path enthält keinen Arbeitsbereich.';
  }

  @override
  String errorWorkspaceCorrupt(String path) {
    return 'Die Datenbank des Arbeitsbereichs in $path ist beschädigt und kann nicht gelesen werden.';
  }

  @override
  String errorWorkspaceDirectoryNotEmpty(String path) {
    return '$path ist nicht leer. Wähle einen leeren oder neuen Ordner für den Arbeitsbereich.';
  }

  @override
  String errorWorkspaceOverlapsInput(String workspace, String input) {
    return 'Der Arbeitsbereich $workspace und die Eingabe $input dürfen nicht ineinander liegen.';
  }

  @override
  String errorInputNotFound(String path) {
    return 'Die Eingabe $path existiert nicht.';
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
