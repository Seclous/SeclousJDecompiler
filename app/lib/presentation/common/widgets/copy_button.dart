import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';

/// Icon button that copies [value] to the clipboard and confirms with a SnackBar.
final class CopyButton extends StatelessWidget {
  final String value;

  /// Tooltip, e.g. "Copy SHA-256".
  final String tooltip;

  const CopyButton({required this.value, required this.tooltip, super.key});

  @override
  Widget build(BuildContext context) {
    // Own semantics node for the tooltip popup (PopupOwner, arc42 TD-1).
    return PopupOwner(
      child: IconButton(
        tooltip: tooltip,
        iconSize: 16,
        visualDensity: VisualDensity.compact,
        icon: const Icon(Icons.copy_outlined),
        onPressed: () async {
          final messenger = ScaffoldMessenger.of(context);
          final message = context.l10n.commonCopied;
          await Clipboard.setData(ClipboardData(text: value));
          messenger.showSnackBar(SnackBar(content: Text(message), duration: const Duration(seconds: 2)));
        },
      ),
    );
  }
}
