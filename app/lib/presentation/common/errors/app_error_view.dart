import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/core/common/errors/app_exception.dart';
import 'package:seclous_jdecompiler/core/common/errors/exception_mapper.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_exception_message.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';

/// Inline view for an error that blocks a screen or section.
class AppErrorView extends StatelessWidget {
  const AppErrorView({super.key, required this.error, this.onRetry});

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final exception = ExceptionMapper.map(error);
    final details = _details(exception);

    return Padding(
      padding: const EdgeInsets.all(Spacing.l),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.error_outline, color: colorScheme.error),
              const SizedBox(width: Spacing.s),
              Flexible(child: Text(appExceptionMessage(exception, l10n))),
            ],
          ),
          if (details != null)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(l10n.commonDetails),
              children: [SelectableText(details, style: Theme.of(context).extension<CodeTheme>()?.textStyle)],
            ),
          if (onRetry != null) ...[
            const SizedBox(height: Spacing.s),
            TextButton(onPressed: onRetry, child: Text(l10n.commonRetry)),
          ],
        ],
      ),
    );
  }

  static String? _details(AppException exception) => exception.cause?.toString();
}

/// Shows a non-blocking error (e.g. from the global error handlers) as a SnackBar.
void showAppError(ScaffoldMessengerState messenger, BuildContext context, Object error) {
  final l10n = context.l10n;
  messenger.showSnackBar(
    SnackBar(
      content: Text(appExceptionMessage(error, l10n)),
      action: SnackBarAction(label: l10n.commonDismiss, onPressed: messenger.hideCurrentSnackBar),
    ),
  );
}
