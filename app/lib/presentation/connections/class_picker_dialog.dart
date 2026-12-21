import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/core/xref/domain/connection.dart';
import 'package:seclous_jdecompiler/presentation/search/search_everywhere_dialog.dart';

/// Lets the user pick a class of any archive for the connection finder (F12): Search Everywhere in its class picker
/// mode (only *Classes*, with the file-mask and archive filters). `null` when dismissed.
Future<ConnectionClassRef?> showConnectionClassPicker(
  BuildContext context, {
  required String title,
  String initialQuery = '',
}) async {
  final target = await showClassPicker(context, title: title, initialQuery: initialQuery);
  if (target == null || !target.isClass) return null;
  return ConnectionClassRef(sha256: target.sha256, archivePath: target.archivePath, entryName: target.entryName);
}
