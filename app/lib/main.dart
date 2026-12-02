import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/app.dart';
import 'package:seclous_jdecompiler/core/common/errors/error_reporter.dart';
import 'package:seclous_jdecompiler/core/common/errors/global_error_handlers.dart';
import 'package:seclous_jdecompiler/services/storage/shared_preferences_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final sharedPreferences = await SharedPreferencesInitializer.initialize();

  final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(sharedPreferences)]);
  installGlobalErrorHandlers(container.read(errorReporterProvider));

  runApp(UncontrolledProviderScope(container: container, child: const SeclousJDecompilerApp()));
}
