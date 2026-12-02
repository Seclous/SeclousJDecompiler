import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/presentation/home/home_screen.dart';
import 'package:seclous_jdecompiler/presentation/settings/settings_screen.dart';

final class Routes {
  const Routes._();

  static const home = '/';
  static const settings = '/settings';

  static Map<String, WidgetBuilder> get routes => {
    home: (context) => const HomeScreen(),
    settings: (context) => const SettingsScreen(),
  };
}
