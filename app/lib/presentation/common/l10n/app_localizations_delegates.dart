import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/l10n/generated/app_localizations.dart';

/// Delegates for MaterialApp.
///
/// Don't use `AppLocalizations.localizationsDelegates`: gen-l10n still emits the
/// `flutter_localizations` delegates, which don't serve `material_ui` widgets (Material was
/// decoupled from the framework). `material_ui`'s delegates cover Widgets, Material and Cupertino.
const appLocalizationsDelegates = <LocalizationsDelegate<Object?>>[
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

const appSupportedLocales = AppLocalizations.supportedLocales;
