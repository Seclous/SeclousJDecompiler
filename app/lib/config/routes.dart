import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/presentation/dashboard/dashboard_screen.dart';
import 'package:seclous_jdecompiler/presentation/settings/settings_screen.dart';

final class Routes {
  const Routes._();

  static const home = '/';
  static const settings = '/settings';

  static Map<String, WidgetBuilder> get routes => {
    home: (context) => const DashboardScreen(),
    settings: (context) => const SettingsScreen(),
  };
}
