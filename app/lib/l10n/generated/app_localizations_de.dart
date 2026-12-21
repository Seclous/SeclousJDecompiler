// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Java Decompiler';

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
  String get dashboardTabFindings => 'Diagnosen';

  @override
  String get dashboardWorkspaceNone => 'Kein Arbeitsbereich';

  @override
  String get dashboardWorkspaceSwitcherTooltip => 'Arbeitsbereich wechseln';

  @override
  String get dashboardSearchHint => 'Suchen…';

  @override
  String get dashboardSearchShortcut => 'Strg+Umschalt+F';

  @override
  String get dashboardSearchUnavailable => 'Öffne einen Arbeitsbereich, um zu suchen.';

  @override
  String get dashboardTabsMenuTooltip => 'Alle Ansichten';

  @override
  String get dashboardSettingsTooltip => 'Einstellungen (Strg+,)';

  @override
  String get dashboardBackTooltip => 'Zurück (Alt+←)';

  @override
  String get dashboardForwardTooltip => 'Vorwärts (Alt+→)';

  @override
  String get dashboardStatusNoWorkspace => 'Kein Arbeitsbereich geöffnet';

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
      other: '$count Einträge wurden übersprungen oder haben die Prüfung nicht bestanden (siehe Diagnosen)',
      one: '1 Eintrag wurde übersprungen oder hat die Prüfung nicht bestanden (siehe Diagnosen)',
    );
    return '$_temp0';
  }

  @override
  String get extractionFolder => 'Ordner';

  @override
  String get decompileStart => 'Dekompilieren';

  @override
  String get decompileNotScanned => 'Scannen Sie die Eingaben vor dem Dekompilieren.';

  @override
  String get decompileAllDone => 'Alle Archive sind dekompiliert.';

  @override
  String get decompileJobTitle => 'Dekompilierung';

  @override
  String decompileProgress(
    String done,
    String total,
    String archives,
    String archivesTotal,
    String failed,
    String elapsed,
  ) {
    return '$done / $total Klassen · $archives / $archivesTotal Archive · $failed fehlgeschlagen · $elapsed';
  }

  @override
  String get decompileCancelled =>
      'Die Dekompilierung wurde abgebrochen. Bisher dekompilierte Klassen bleiben erhalten.';

  @override
  String get decompileArchive => 'Archiv dekompilieren';

  @override
  String get decompileBusy => 'Ein anderer Vorgang läuft gerade.';

  @override
  String get decompilationCardTitle => 'Dekompilierung';

  @override
  String get decompilationNoneMessage =>
      'Klassen werden beim Öffnen dekompiliert (Vineflower, CFR als Rückfall) oder alle auf einmal mit „Dekompilieren“. Benötigt Java 17 oder neuer.';

  @override
  String decompilationStatus(String done, String total) {
    return '$done von $total Archiven vollständig dekompiliert';
  }

  @override
  String decompilationClasses(String count, String fallback) {
    return '$count Klassen zwischengespeichert · $fallback per CFR';
  }

  @override
  String decompilationFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Klassen konnten nicht dekompiliert werden (siehe Diagnosen)',
      one: '1 Klasse konnte nicht dekompiliert werden (siehe Diagnosen)',
    );
    return '$_temp0';
  }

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
  String get overviewStatFindings => 'Diagnosen';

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
  String get overviewLatestFindings => 'Neueste Diagnosen';

  @override
  String get overviewNoFindings => 'Keine Diagnosen.';

  @override
  String get findingSeverityError => 'Fehler';

  @override
  String get findingSeverityWarning => 'Warnung';

  @override
  String get findingTypeArchiveCorrupt => 'Archiv beschädigt';

  @override
  String get findingTypeUnsupportedArchive => 'Nicht unterstütztes Archiv';

  @override
  String get findingTypePathTraversal => 'Pfad-Traversal abgewiesen';

  @override
  String get findingTypeNestingTooDeep => 'Zu tief verschachtelt';

  @override
  String get findingTypePermissionDenied => 'Zugriff verweigert';

  @override
  String get findingTypeInputNotFound => 'Eingabe nicht gefunden';

  @override
  String get findingTypeChecksumMismatch => 'Prüfsumme abweichend';

  @override
  String get findingTypeArchiveChanged => 'Archiv geändert';

  @override
  String get findingTypeWriteFailed => 'Schreiben fehlgeschlagen';

  @override
  String get findingTypeDecompilerFailed => 'Dekompilierung fehlgeschlagen';

  @override
  String get findingTypeDecompilerTimeout => 'Dekompilierung: Zeitüberschreitung';

  @override
  String get findingTypeClassFileCorrupt => 'Klassendatei beschädigt';

  @override
  String get findingTypeUnknown => 'Sonstige';

  @override
  String get findingJobScan => 'Scan';

  @override
  String get findingJobExtract => 'Extraktion';

  @override
  String get findingJobIndex => 'Index';

  @override
  String get findingJobDecompile => 'Dekompilierung';

  @override
  String get findingJobUnknown => 'Sonstige';

  @override
  String get findingsFilterHint => 'Nach Pfad oder Meldung filtern…';

  @override
  String findingsSeverityAll(String count) {
    return 'Alle $count';
  }

  @override
  String findingsSeverityErrors(String count) {
    return 'Fehler $count';
  }

  @override
  String findingsSeverityWarnings(String count) {
    return 'Warnungen $count';
  }

  @override
  String get findingsTypeAll => 'Alle Typen';

  @override
  String findingsTypeChip(String type, String count) {
    return '$type $count';
  }

  @override
  String get findingsColumnSeverity => 'Schweregrad';

  @override
  String get findingsColumnType => 'Typ';

  @override
  String get findingsColumnItem => 'Element';

  @override
  String get findingsColumnJob => 'Job';

  @override
  String get findingsColumnTime => 'Zeit';

  @override
  String findingsShown(String shown, String total) {
    return '$shown von $total Diagnosen';
  }

  @override
  String get findingsEmptyTitle => 'Keine Diagnosen';

  @override
  String get findingsEmptyMessage => 'Scan, Extraktion, Indexierung und Dekompilierung haben keine Probleme gefunden.';

  @override
  String get findingsNoMatch => 'Keine Diagnose passt zum Filter.';

  @override
  String get findingsClearFilter => 'Filter zurücksetzen';

  @override
  String get findingsSelectHint => 'Diagnose auswählen, um die Details zu sehen.';

  @override
  String get findingsDetailTitle => 'Diagnose';

  @override
  String get findingsDetailSeverity => 'Schweregrad';

  @override
  String get findingsDetailType => 'Typ';

  @override
  String get findingsDetailPath => 'Pfad';

  @override
  String get findingsDetailArchive => 'Archiv';

  @override
  String get findingsDetailSha256 => 'SHA-256';

  @override
  String get findingsDetailJob => 'Job';

  @override
  String get findingsDetailTime => 'Zeit';

  @override
  String get findingsDetailTechnical => 'Technische Details';

  @override
  String get findingsArchiveGone => 'Das Archiv ist nicht mehr im Bestand (neu gescannt oder Eingabe entfernt).';

  @override
  String get findingsOpenArchive => 'Archiv öffnen';

  @override
  String get findingsOpenClass => 'Klasse öffnen';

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
  String get settingsLayoutLabel => 'Ansicht';

  @override
  String get settingsLayoutHelp =>
      'Breiten von Bereichen, die Sie durch Ziehen eines Trenners ändern, werden gespeichert.';

  @override
  String get settingsLayoutReset => 'Ansicht zurücksetzen';

  @override
  String get settingsLayoutResetDone => 'Ansicht zurückgesetzt';

  @override
  String get settingsJavaLabel => 'Java für den Decompiler';

  @override
  String get settingsJavaHelp =>
      'Java 17 oder neuer. Geben Sie ein Java-Home, dessen bin-Ordner oder die java-Datei an – oder lassen Sie das Feld leer, um JAVA_HOME und danach PATH zu verwenden.';

  @override
  String get settingsJavaPath => 'Java-Pfad';

  @override
  String get settingsJavaAutomatic => 'Automatisch (JAVA_HOME, dann PATH)';

  @override
  String get settingsJavaBrowse => 'Durchsuchen …';

  @override
  String get settingsJavaApply => 'Übernehmen';

  @override
  String get settingsJavaReset => 'Automatisch erkennen';

  @override
  String get settingsJavaRedetect => 'Erneut suchen';

  @override
  String get settingsJavaDetecting => 'Java wird gesucht …';

  @override
  String settingsJavaFound(String version, String source) {
    return 'Java $version ($source)';
  }

  @override
  String get settingsJavaSourceConfigured => 'konfigurierter Pfad';

  @override
  String get settingsJavaSourceJavaHome => 'aus JAVA_HOME';

  @override
  String get settingsJavaSourcePath => 'aus PATH';

  @override
  String get settingsJavaNoJavap =>
      'Kein javap gefunden (eine JRE, kein JDK): Die Bytecode-Ansicht wird nicht verfügbar sein.';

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
    return '$path hat sich seit dem letzten Scan geändert. Scannen Sie erneut, um den neuen Inhalt zu übernehmen.';
  }

  @override
  String errorEntryWriteFailed(String path) {
    return '$path konnte nicht in den Arbeitsbereich geschrieben werden.';
  }

  @override
  String errorClassFileCorrupt(String path) {
    return '$path ist keine lesbare Klassendatei.';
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
  String get errorDecompilerUnavailable =>
      'Der Decompiler konnte nicht gestartet werden. Prüfen Sie die Java-Einstellung.';

  @override
  String get errorDisassemblerUnavailable =>
      'Die Bytecode-Ansicht braucht ein JDK (javap). Wählen Sie in den Einstellungen ein JDK.';

  @override
  String errorDisassemblerFailed(String className) {
    return 'javap konnte $className nicht disassemblieren.';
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

  @override
  String get commonYes => 'Ja';

  @override
  String get commonNo => 'Nein';

  @override
  String get commonCopied => 'Kopiert';

  @override
  String get commonExpand => 'Aufklappen';

  @override
  String get commonCollapse => 'Zuklappen';

  @override
  String get commonResizePane => 'Ziehen zum Ändern der Breite, Doppelklick zum Zurücksetzen';

  @override
  String get commonExpandAll => 'Alle aufklappen';

  @override
  String get commonCollapseAll => 'Alle zuklappen';

  @override
  String get commonFilterHint => 'Filtern';

  @override
  String get commonNothingFound => 'Nichts entspricht dem Filter.';

  @override
  String get overviewShowAll => 'Alle anzeigen';

  @override
  String archivesTitleCount(String count) {
    return 'Archive ($count)';
  }

  @override
  String get archivesFilterHint => 'Nach Name, Pfad, GAV oder SHA-256 filtern';

  @override
  String get archivesNested => 'Verschachtelt';

  @override
  String get archivesFlat => 'Flach';

  @override
  String get archivesNoMatch => 'Kein Archiv entspricht dem Filter.';

  @override
  String get archivesColumnArchive => 'Archiv';

  @override
  String get archivesColumnGav => 'Maven-GAV';

  @override
  String get archivesColumnFindings => 'Diagnosen';

  @override
  String get archivesColumnSha256 => 'SHA-256';

  @override
  String get archivesFacetType => 'Typ';

  @override
  String get archivesFacetJava => 'Java-Version';

  @override
  String get archivesFacetStatus => 'Status';

  @override
  String archivesJavaVersion(String version) {
    return 'Java $version';
  }

  @override
  String get archivesNoClasses => 'Keine Klassen';

  @override
  String get archivesStatusFindings => 'Mit Diagnosen';

  @override
  String get archivesStatusDuplicates => 'Duplikate';

  @override
  String get archivesStatusExtracted => 'Entpackt';

  @override
  String get archivesStatusSigned => 'Signiert';

  @override
  String get archivesStatusMultiRelease => 'Multi-Release';

  @override
  String get archivesClearFilters => 'Filter zurücksetzen';

  @override
  String get archiveTabOverview => 'Übersicht';

  @override
  String archiveTabClasses(int count) {
    return 'Klassen ($count)';
  }

  @override
  String archiveTabFiles(int count) {
    return 'Dateien ($count)';
  }

  @override
  String archiveTabNested(int count) {
    return 'Enthaltene Archive ($count)';
  }

  @override
  String archiveTabFindings(int count) {
    return 'Diagnosen ($count)';
  }

  @override
  String archiveAutomaticModule(String name) {
    return 'Modul $name';
  }

  @override
  String get archiveMultiRelease => 'Multi-Release';

  @override
  String get archiveSigned => 'Signiert';

  @override
  String archiveDuplicateCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Fundorte', one: '1 Fundort');
    return '$_temp0';
  }

  @override
  String get archiveNotExtracted => 'Nicht entpackt';

  @override
  String archiveChecksumMismatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Prüfsummenfehler',
      one: '1 Prüfsummenfehler',
    );
    return '$_temp0';
  }

  @override
  String get archiveVerified => 'CRC32 geprüft';

  @override
  String archivePackages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Pakete',
      one: '1 Paket',
      zero: 'Keine Pakete',
    );
    return '$_temp0';
  }

  @override
  String get archiveStatEntries => 'Einträge';

  @override
  String archiveUncompressed(String size) {
    return '$size unkomprimiert';
  }

  @override
  String archiveMajor(String major) {
    return 'Major $major';
  }

  @override
  String get archivePackagesTitle => 'Pakete';

  @override
  String get archiveNoPackages => 'Keine Klassen.';

  @override
  String archiveClassCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Klassen', one: '1 Klasse');
    return '$_temp0';
  }

  @override
  String archiveTabPackages(int count) {
    return 'Pakete ($count)';
  }

  @override
  String archiveShowAllPackages(int count) {
    return 'Alle $count anzeigen';
  }

  @override
  String get archiveColumnPackage => 'Paket';

  @override
  String archiveMorePackages(int count) {
    return '+$count weitere';
  }

  @override
  String get archiveCopyManifest => 'Manifest kopieren';

  @override
  String get archiveNoManifest => 'Kein Manifest.';

  @override
  String get archiveIdentity => 'Identität';

  @override
  String get archiveCopySha256 => 'SHA-256 kopieren';

  @override
  String get archiveCopyPath => 'Pfad kopieren';

  @override
  String get archiveBreadcrumbRoot => 'Alle Archive';

  @override
  String get archiveNone => 'keine';

  @override
  String archiveReleases(String releases) {
    return 'Ja · Java $releases';
  }

  @override
  String archiveLocations(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Fundorte ($count)', one: 'Fundort');
    return '$_temp0';
  }

  @override
  String get archiveExtraction => 'Entpacken';

  @override
  String get archiveExtractedTo => 'Ordner';

  @override
  String get archiveExtractedAt => 'Entpackt';

  @override
  String archiveExtractedFiles(String count, String size) {
    return '$count Dateien · $size';
  }

  @override
  String get archiveProblems => 'Übersprungene Einträge';

  @override
  String get archiveColumnCompressed => 'Komprimiert';

  @override
  String get archiveColumnVerified => 'Geprüft';

  @override
  String get archiveNoNested => 'Dieses Archiv enthält keine weiteren Archive.';

  @override
  String get classViewDefaultPackage => '(Standardpaket)';

  @override
  String get classViewTreeLocate => 'Geöffnete Klasse auswählen';

  @override
  String classViewReleasePackage(String package, String release) {
    return '$package (Java $release)';
  }

  @override
  String get classViewPick => 'Wählen Sie links eine Klasse.';

  @override
  String get classViewInfo => 'Klasseninfo';

  @override
  String get classViewCloseTab => 'Schließen';

  @override
  String get classViewCloseOthers => 'Andere schließen';

  @override
  String get classViewCloseLeft => 'Tabs links schließen';

  @override
  String get classViewCloseRight => 'Tabs rechts schließen';

  @override
  String get classViewCloseAll => 'Alle schließen';

  @override
  String classViewTabsMenuTooltip(int count) {
    return 'Alle geöffneten Klassen ($count)';
  }

  @override
  String get classViewOutline => 'Gliederung';

  @override
  String get classViewSource => 'Quelltext';

  @override
  String get classViewBytecode => 'Bytecode';

  @override
  String get classViewCodeShortcuts => 'Suchen: Strg+F · Gehe zu Zeile: Strg+G';

  @override
  String get classViewHex => 'Hex';

  @override
  String get sourceByVineflower => 'Mit Vineflower dekompiliert';

  @override
  String get sourceByCfr => 'Mit CFR dekompiliert (Vineflower ist gescheitert)';

  @override
  String sourceNestedNote(String className) {
    return 'Angezeigt als Teil von $className';
  }

  @override
  String get sourceDecompiling => 'Wird dekompiliert …';

  @override
  String get sourceFailedTitle => 'Diese Klasse konnte nicht dekompiliert werden';

  @override
  String get sourceFailedMessage =>
      'Vineflower und CFR sind beide gescheitert. Gliederung und Hex-Ansicht funktionieren weiterhin.';

  @override
  String get sourceRetry => 'Erneut dekompilieren';

  @override
  String get sourceCopy => 'Quelltext kopieren';

  @override
  String get sourceLinksNeedIndex =>
      'Erstellen Sie den Index in der Übersicht, damit Typ- und Membernamen anklickbar werden.';

  @override
  String get sourceMemberMenuTitle => 'Verwendungen anzeigen von';

  @override
  String sourceUsesPosition(int index, int count, String name) {
    return 'Verwendung $index von $count · $name';
  }

  @override
  String sourceUsesCount(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Verwendungen', one: '1 Verwendung');
    return '$_temp0 · $name';
  }

  @override
  String sourceUsesNone(String name) {
    return 'Keine Verwendung von $name in diesem Quelltext gefunden';
  }

  @override
  String get sourceUsesPrevious => 'Vorherige Verwendung';

  @override
  String get sourceUsesNext => 'Nächste Verwendung';

  @override
  String get sourceUsesClose => 'Schließen';

  @override
  String get usagesShowUses => 'Einzelne Verwendungen anzeigen';

  @override
  String get usagesHideUses => 'Einzelne Verwendungen ausblenden';

  @override
  String get usagesSitesNone => 'Keine Verwendung im dekompilierten Quelltext gefunden';

  @override
  String usagesSiteLine(int line) {
    return 'Zeile $line';
  }

  @override
  String get bytecodeByJavap => 'Disassembliert mit javap -c -p';

  @override
  String get bytecodeCopy => 'Bytecode kopieren';

  @override
  String get bytecodeRunning => 'javap läuft…';

  @override
  String get sourceDetails => 'Details';

  @override
  String get sourceChooseJava => 'Java auswählen …';

  @override
  String get sourceOpenSettings => 'Einstellungen';

  @override
  String get classKindClass => 'Klasse';

  @override
  String get classKindInterface => 'Interface';

  @override
  String get classKindAnnotation => 'Annotation';

  @override
  String get classKindEnum => 'Enum';

  @override
  String get classKindRecord => 'Record';

  @override
  String get classKindModule => 'Modul';

  @override
  String get classInfoName => 'Name';

  @override
  String get classInfoKind => 'Art';

  @override
  String get classInfoVersion => 'Version';

  @override
  String classInfoVersionValue(String version, String java) {
    return '$version · Java $java';
  }

  @override
  String get classInfoAccess => 'Zugriff';

  @override
  String get classInfoExtends => 'Erweitert';

  @override
  String get classInfoImplements => 'Implementiert';

  @override
  String get classInfoSourceFile => 'Quelldatei';

  @override
  String get classInfoSignature => 'Signatur';

  @override
  String get classInfoDebug => 'Debug-Info';

  @override
  String classInfoDebugValue(String lines, String locals) {
    return 'Zeilen: $lines · Lokale: $locals';
  }

  @override
  String get classInfoDeprecated => 'Veraltet';

  @override
  String get classInfoConstantPool => 'Konstantenpool';

  @override
  String classInfoFields(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Felder',
      one: '1 Feld',
      zero: 'Keine Felder',
    );
    return '$_temp0';
  }

  @override
  String classInfoMethods(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Methoden',
      one: '1 Methode',
      zero: 'Keine Methoden',
    );
    return '$_temp0';
  }

  @override
  String get entryText => 'Text';

  @override
  String get entryNotText => 'Dieser Eintrag ist kein Text.';

  @override
  String get entryStored => 'gespeichert';

  @override
  String entryDeflated(String size) {
    return 'deflate · $size';
  }

  @override
  String entryTruncated(String shown, String total) {
    return 'Die ersten $shown von $total werden angezeigt.';
  }

  @override
  String get xrefStart => 'Indizieren';

  @override
  String get xrefBuild => 'Index aufbauen';

  @override
  String get xrefBusy => 'Nicht verfügbar, während ein Scan oder eine Indizierung läuft.';

  @override
  String get xrefNotScanned => 'Zuerst die Eingaben scannen.';

  @override
  String get xrefAllDone => 'Alle Archive sind indiziert.';

  @override
  String get xrefJobTitle => 'Querverweis-Index wird aufgebaut';

  @override
  String xrefProgress(String done, String total, String classes, String elapsed) {
    return '$done / $total Archive · $classes Klassen · $elapsed';
  }

  @override
  String get xrefCancelled => 'Die Indizierung wurde abgebrochen. Bereits indizierte Archive bleiben erhalten.';

  @override
  String get xrefCardTitle => 'Querverweis-Index';

  @override
  String get xrefNoneMessage =>
      'Noch nicht aufgebaut. Indizieren Sie die Archive, um zu sehen, wer welche Klasse verwendet, welche Archive voneinander abhängen und welche Verweise unaufgelöst sind.';

  @override
  String xrefStatus(String done, String total) {
    return '$done von $total Archiven indiziert';
  }

  @override
  String xrefCounts(String classes, String refs, String deps) {
    return '$classes Klassen · $refs Verweise · $deps Abhängigkeiten';
  }

  @override
  String xrefUnresolvedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count referenzierte Klassen wurden in keinem Archiv gefunden',
      one: '1 referenzierte Klasse wurde in keinem Archiv gefunden',
    );
    return '$_temp0';
  }

  @override
  String get classViewUsages => 'Verwendungen';

  @override
  String get usagesNotIndexed =>
      'Dieses Archiv ist noch nicht im Querverweis-Index. Bauen Sie den Index auf, um zu sehen, wer diese Klasse verwendet.';

  @override
  String get usagesOf => 'Verwendungen von';

  @override
  String get usagesWholeClass => 'Klasse';

  @override
  String usagesUseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Verwendungen', one: '1 Verwendung');
    return '$_temp0';
  }

  @override
  String usagesUsedBy(String count) {
    return 'Verwendet von ($count)';
  }

  @override
  String usagesUses(String count) {
    return 'Verwendet ($count)';
  }

  @override
  String get usagesNoneUsedBy => 'Keine indizierte Klasse verweist darauf.';

  @override
  String get usagesNoneUses => 'Sie verweist auf keine anderen Klassen.';

  @override
  String get usagesPlatform => 'JDK';

  @override
  String get usagesUnresolved => 'nicht gefunden';

  @override
  String get usagesUnresolvedHint => 'Referenziert, aber in keinem gescannten Archiv gefunden.';

  @override
  String get archiveTabDependencies => 'Abhängigkeiten';

  @override
  String get archiveDependenciesNotIndexed => 'Dieses Archiv ist noch nicht im Querverweis-Index.';

  @override
  String dependenciesDependsOn(int count) {
    return 'Hängt ab von ($count)';
  }

  @override
  String dependenciesUsedBy(int count) {
    return 'Verwendet von ($count)';
  }

  @override
  String get dependenciesNoneDependsOn => 'Hängt von keinem anderen gescannten Archiv ab.';

  @override
  String get dependenciesNoneUsedBy => 'Kein gescanntes Archiv hängt davon ab.';

  @override
  String dependenciesRefs(String refs, String classes) {
    return '$refs Verweise · $classes Klassen';
  }

  @override
  String get dependencyViewGraph => 'Graph';

  @override
  String get dependencyViewList => 'Liste';

  @override
  String dependencyGraphMore(int count) {
    return '+$count weitere – Liste zeigen';
  }

  @override
  String dependencyGraphPlatform(int count) {
    return 'JDK · $count Klassen';
  }

  @override
  String dependencyGraphUnresolved(int count) {
    return 'Unaufgelöst · $count Klassen';
  }

  @override
  String dependencyGraphClasses(String count) {
    return '$count Klassen';
  }

  @override
  String unresolvedTitle(int count) {
    return 'Unaufgelöste Verweise ($count)';
  }

  @override
  String get unresolvedTitlePlain => 'Unaufgelöste Verweise';

  @override
  String get unresolvedHint => 'Referenziert, aber in keinem gescannten Archiv gefunden (JDK-Klassen ausgenommen).';

  @override
  String get unresolvedNone => 'Alle referenzierten Klassen wurden gefunden.';

  @override
  String unresolvedRefs(String refs) {
    return '$refs Verweise';
  }

  @override
  String unresolvedRefsInArchives(String refs, int archives) {
    String _temp0 = intl.Intl.pluralLogic(archives, locale: localeName, other: '$archives Archive', one: '1 Archiv');
    return '$refs Verweise · $_temp0';
  }

  @override
  String unresolvedMore(int count) {
    return '$count weitere anzeigen';
  }

  @override
  String get commonClose => 'Schließen';

  @override
  String get searchTabAll => 'Alles';

  @override
  String get searchTabClasses => 'Klassen';

  @override
  String get searchTabMembers => 'Member';

  @override
  String get searchTabFiles => 'Dateien';

  @override
  String get searchTabArchives => 'Archive';

  @override
  String get searchEverywhereHint =>
      'Klassen-, Member-, Datei- oder Archivnamen eingeben (* Platzhalter, StrUt = StringUtils, Foo:42)';

  @override
  String get searchGoToFileHint => 'Dateinamen oder Pfad eingeben (* Platzhalter, config/*.xml, Foo.java:42)';

  @override
  String get searchEverywhereEmpty => 'Tippen, um den ganzen Arbeitsbereich zu durchsuchen.';

  @override
  String get searchEverywhereFooter =>
      '↑↓ auswählen · Enter öffnen · Tab nächster Reiter · Esc schließen · Strg+Umschalt+F Alles · Strg+Umschalt+N Dateien';

  @override
  String get searchNothingFound => 'Nichts gefunden.';

  @override
  String get searchNeedsIndex =>
      'Klassen, Member und Dateien sind durchsuchbar, sobald der Arbeitsbereich indiziert ist (Übersicht → Indizieren). Archive werden schon gefunden.';

  @override
  String get searchInvalidRegex => 'Ungültiger regulärer Ausdruck';

  @override
  String get searchMatchCase => 'Groß-/Kleinschreibung beachten';

  @override
  String get searchWholeWords => 'Ganze Wörter';

  @override
  String get searchRegex => 'Regulärer Ausdruck (sonst steht * für beliebigen Text)';

  @override
  String get searchTabText => 'Text';

  @override
  String get searchTextHint => 'Text in Quelltexten und Dateien eingeben (* Platzhalter)';

  @override
  String get searchTextEmpty =>
      'Durchsucht dekompilierte Quelltexte, Textdateien (XML, Properties, Manifeste, …) und die String-Konstanten noch nicht dekompilierter Klassen.';

  @override
  String get searchTextNeedsIndex =>
      'Dateiinhalte sind durchsuchbar, sobald der Arbeitsbereich indiziert ist (Übersicht → Indizieren).';

  @override
  String searchTextSummary(int matches, int files) {
    String _temp0 = intl.Intl.pluralLogic(matches, locale: localeName, other: '$matches Treffer', one: '1 Treffer');
    String _temp1 = intl.Intl.pluralLogic(files, locale: localeName, other: '$files Dateien', one: '1 Datei');
    return '$_temp0 in $_temp1';
  }

  @override
  String searchTextProgress(int searched, int total) {
    return 'Suche… $searched / $total Dateien';
  }

  @override
  String searchTextTruncated(String count) {
    return 'nach $count Treffern angehalten';
  }

  @override
  String searchTextNotIndexed(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Archive sind', one: '1 Archiv ist');
    return '$_temp0 noch nicht indiziert (Übersicht → Indizieren)';
  }

  @override
  String searchTextConstantsNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Klassen sind', one: '1 Klasse ist');
    return '$_temp0 nicht dekompiliert: nur ihre String-Konstanten und Membernamen wurden durchsucht (dekompilieren, um ihren Quelltext zu durchsuchen)';
  }

  @override
  String get searchTextConstantsOnly => 'nur Konstanten';

  @override
  String get findHint => 'In dieser Datei suchen';

  @override
  String get findNoMatches => 'Keine Treffer';

  @override
  String findPosition(int index, int count) {
    return '$index / $count';
  }

  @override
  String get findPrevious => 'Vorheriger Treffer (Umschalt+F3)';

  @override
  String get findNext => 'Nächster Treffer (F3)';

  @override
  String get findClose => 'Schließen (Esc)';

  @override
  String goToLineHint(int count) {
    return 'Gehe zu Zeile (1–$count)';
  }

  @override
  String get goToLineInvalid => 'Zeilennummer eingeben';

  @override
  String get goToLineGo => 'Los';

  @override
  String get archiveFindInArchive => 'Im Archiv suchen';

  @override
  String get archiveFindInArchiveTooltip => 'Klassen, Member und Dateien dieses Archivs durchsuchen';

  @override
  String get searchFilterMask => 'Dateimaske';

  @override
  String get searchFilterMaskHint => '*.java, *.xml, !*Test*';

  @override
  String get searchFilterArchiveHint => 'Archiv nach Name oder Pfad suchen';

  @override
  String get searchFilterAllArchives => 'Alle Archive';

  @override
  String get searchFilterArchive => 'Archiv';

  @override
  String get searchFilterNested => 'Verschachtelte Archive einschließen';

  @override
  String get searchFilterClear => 'Filter zurücksetzen';

  @override
  String get searchHistoryTooltip => 'Letzte Suchen (Alt+↓)';

  @override
  String get searchHistoryClear => 'Letzte Suchen löschen';

  @override
  String get searchPin => 'Ergebnisse anheften';

  @override
  String get searchPinTooltip => 'Ergebnisse in einem Bereich behalten, während Sie weiter navigieren (Strg+Enter)';

  @override
  String get searchResultsTitle => 'Suchergebnisse';

  @override
  String searchResultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Treffer', one: '1 Treffer');
    return '$_temp0';
  }

  @override
  String get searchResultsClose => 'Suchergebnisse schließen';

  @override
  String get searchResultsFind => 'In Ergebnissen suchen (Strg+F)';

  @override
  String get dashboardTabConnections => 'Verbindungen';

  @override
  String get connectionsClassA => 'Klasse A';

  @override
  String get connectionsClassB => 'Klasse B';

  @override
  String get connectionsPickClass => 'Klasse wählen…';

  @override
  String get connectionsSwap => 'Klasse A und Klasse B tauschen';

  @override
  String get connectionsFlags => 'Markierte Klassen';

  @override
  String connectionsFlagsCount(int count) {
    return 'Markierte Klassen: $count';
  }

  @override
  String get connectionsFlagsTooltip => 'Ketten über markierte Klassen werden nicht angezeigt';

  @override
  String get connectionsFlagsNone => 'Keine markierten Klassen';

  @override
  String get connectionsFlagAdd => 'Klasse markieren…';

  @override
  String get connectionsFlagClear => 'Alle Markierungen entfernen';

  @override
  String get connectionsFlag => 'Klasse markieren (blendet die Ketten über sie aus)';

  @override
  String get connectionsUnflag => 'Markierung entfernen';

  @override
  String get connectionsFlagHint => 'Rechtsklick markiert die Klasse';

  @override
  String get connectionsPickFlagTitle => 'Zu markierende Klasse wählen';

  @override
  String connectionsHiddenCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Ketten über markierte Klassen ausgeblendet',
      one: '1 Kette über markierte Klassen ausgeblendet',
    );
    return '$_temp0';
  }

  @override
  String get connectionsMaxHops => 'Max. Schritte';

  @override
  String get connectionsFind => 'Suchen';

  @override
  String get connectionsCancel => 'Abbrechen';

  @override
  String get connectionsSearching => 'Suche nach Ketten…';

  @override
  String get connectionsIntroTitle => 'Verbindungen zwischen zwei Klassen finden';

  @override
  String get connectionsIntroMessage =>
      'Wähle zwei Klassen (aus beliebigen Archiven), um jede Kette von Klassenreferenzen von A nach B aufzulisten; der Tauschen-Knopf zeigt B nach A. Es zählen explizite Referenzen im Bytecode und implizite Verknüpfungen (generische Typargumente, Reflection-Strings, Konfigurationsdateien, Implementierungen eines Interfaces); das Menü „Verbindungsarten“ legt fest, welche.';

  @override
  String get connectionsNeedIndexTitle => 'Die Verbindungssuche braucht den Index';

  @override
  String get connectionsNeedIndexMessage =>
      'Erstelle den Referenzindex, um nach Ketten von Klassenreferenzen zu suchen.';

  @override
  String get connectionsNoneTitle => 'Keine Verbindung gefunden';

  @override
  String connectionsNoneMessage(String from, String to, int hops) {
    return 'Keine Kette mit höchstens $hops Schritten führt von $from nach $to. Erhöhe die Schritte, wähle mehr Verbindungsarten oder tausche die Klassen.';
  }

  @override
  String connectionsAllHidden(String from, String to) {
    return 'Jede Kette von $from nach $to führt über eine markierte Klasse.';
  }

  @override
  String connectionsOtherDirection(String from, String to, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Ketten',
      one: '1 Kette',
      zero: 'keine Kette',
    );
    return '$from → $to: $_temp0';
  }

  @override
  String get connectionsShowOther => 'Anzeigen';

  @override
  String get connectionsViewChains => 'Ketten';

  @override
  String get connectionsViewMeetings => 'Treffpunkte';

  @override
  String connectionsMeetingsTitle(String a, String b) {
    return 'Treffpunkte von $a und $b';
  }

  @override
  String connectionsMeetingsSummary(int users, int dependencies) {
    String _temp0 = intl.Intl.pluralLogic(
      users,
      locale: localeName,
      other: '$users gemeinsame Nutzer',
      one: '1 gemeinsamer Nutzer',
    );
    String _temp1 = intl.Intl.pluralLogic(
      dependencies,
      locale: localeName,
      other: '$dependencies gemeinsame Abhängigkeiten',
      one: '1 gemeinsame Abhängigkeit',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get connectionsMeetingsNoneTitle => 'Kein Treffpunkt gefunden';

  @override
  String connectionsMeetingsNoneMessage(String a, String b, int hops) {
    return 'Keine Klasse ist mit $a und $b verbunden, und beide sind mit keiner gemeinsamen Klasse verbunden, jeweils innerhalb von $hops Schritten. Ketten über markierte Klassen sind ausgenommen.';
  }

  @override
  String connectionsMeetingsTruncated(int count) {
    return 'Es gibt weitere Treffpunkte; nur die ersten $count jeder Art werden angezeigt. Verringere die max. Schritte, um das Ergebnis einzugrenzen.';
  }

  @override
  String connectionsCommonUsers(int count) {
    return 'Gemeinsame Nutzer ($count): verweisen auf beide';
  }

  @override
  String connectionsCommonDependencies(int count) {
    return 'Gemeinsame Abhängigkeiten ($count): beide verweisen darauf';
  }

  @override
  String connectionsMeetingHops(int first, int second) {
    return '$first + $second Schritte';
  }

  @override
  String get connectionsFromNotIndexed =>
      'Klasse A ist nicht im Index. Führe „Indizieren“ aus, um ihr Archiv aufzunehmen.';

  @override
  String get connectionsToNotIndexed =>
      'Klasse B ist nicht im Index. Führe „Indizieren“ aus, um ihr Archiv aufzunehmen.';

  @override
  String get connectionsSameClass =>
      'Klasse A und Klasse B sind dieselbe Klasse (verschachtelte Klassen zählen als ihre äußere Klasse).';

  @override
  String connectionsSummary(int count, int hops) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count Ketten', one: '1 Kette');
    String _temp1 = intl.Intl.pluralLogic(hops, locale: localeName, other: '$hops Schritte', one: '1 Schritt');
    return '$_temp0 · kürzeste $_temp1';
  }

  @override
  String connectionsTruncated(int count) {
    return 'Es gibt weitere Ketten; nur die ersten $count werden angezeigt. Verringere die max. Schritte, um das Ergebnis einzugrenzen.';
  }

  @override
  String connectionsHops(int hops) {
    String _temp0 = intl.Intl.pluralLogic(hops, locale: localeName, other: '$hops Schritte', one: '1 Schritt');
    return '$_temp0';
  }

  @override
  String get connectionsShowChain => 'Schritte dieser Kette anzeigen';

  @override
  String get connectionsHideChain => 'Schritte ausblenden';

  @override
  String get connectionsTypes => 'Verbindungsarten';

  @override
  String get connectionsTypesAll => 'Alle';

  @override
  String connectionsTypesCount(int count, int total) {
    return '$count von $total';
  }

  @override
  String get connectionsTypesExplicit => 'Explizit (Bytecode)';

  @override
  String get connectionsTypesImplicit => 'Implizit';

  @override
  String get connectionsTypesSelectAll => 'Alle auswählen';

  @override
  String get connectionTypeInheritance => 'Vererbung';

  @override
  String get connectionTypeAnnotation => 'Annotation';

  @override
  String get connectionTypeTypeUse => 'Typverwendung';

  @override
  String get connectionTypeField => 'Feldzugriff';

  @override
  String get connectionTypeMethod => 'Methodenaufruf';

  @override
  String get connectionTypeGeneric => 'Generisches Typargument';

  @override
  String get connectionTypeReflection => 'Reflection-String';

  @override
  String get connectionTypeConfiguration => 'Konfigurationsdatei';

  @override
  String get connectionTypeDispatch => 'Möglicher Dispatch';

  @override
  String connectionsDispatchSkipped(String names, int limit) {
    return 'Keine Dispatch-Schritte von $names: mehr als $limit direkte Untertypen.';
  }

  @override
  String connectionsHopSourceOf(String name) {
    return 'Verwendungen in $name';
  }

  @override
  String get connectionsHopConfigFiles => 'Konfigurationsdateien';

  @override
  String connectionsConfigLine(int line) {
    return 'Zeile $line';
  }

  @override
  String get connectionsPickClassATitle => 'Klasse A wählen';

  @override
  String get connectionsPickClassBTitle => 'Klasse B wählen';

  @override
  String get searchPickClassHint => 'Klassenname eingeben (* als Platzhalter, StrUt = StringUtils)';

  @override
  String get searchPickClassFooter => '↑↓ auswählen · Enter übernehmen · Esc abbrechen';
}
