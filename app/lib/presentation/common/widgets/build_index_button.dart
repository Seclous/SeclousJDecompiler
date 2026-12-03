import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/core/scan/state/scan_provider.dart';
import 'package:seclous_jdecompiler/core/xref/state/xref_provider.dart';
import 'package:seclous_jdecompiler/presentation/common/errors/app_error_view.dart';
import 'package:seclous_jdecompiler/presentation/common/l10n/l10n_extension.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';

/// Starts the cross-reference index job (F6.1) from views that need it; while it runs, a progress
/// indicator. Errors and cancellation are reported as a SnackBar. Disabled while a scan runs.
final class BuildIndexButton extends ConsumerWidget {
  /// Filled (primary action of an empty state) or outlined.
  final bool filled;

  const BuildIndexButton({this.filled = true, super.key});

  Future<void> _start(BuildContext context, WidgetRef ref) async {
    await ref.read(xrefJobProvider.notifier).start();
    if (!context.mounted) return;
    final job = ref.read(xrefJobProvider);
    final messenger = ScaffoldMessenger.of(context);
    if (job.error != null) {
      showAppError(messenger, context, job.error!);
    } else if (job.cancelled) {
      messenger.showSnackBar(SnackBar(content: Text(context.l10n.xrefCancelled)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final job = ref.watch(xrefJobProvider);
    final scanning = ref.watch(scanJobProvider.select((s) => s.isActive));

    if (job.isActive) {
      final progress = job.progress;
      return Row(
        key: const Key('xref.build.running'),
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              value: job.status == XrefJobStatus.cancelling ? null : progress?.fraction,
            ),
          ),
          const SizedBox(width: Spacing.s),
          Text(l10n.xrefJobTitle, style: Theme.of(context).textTheme.bodySmall),
        ],
      );
    }

    final onPressed = scanning ? null : () => _start(context, ref);
    const icon = Icon(Icons.hub_outlined, size: 18);
    final label = Text(l10n.xrefBuild);
    final button = filled
        ? FilledButton.icon(key: const Key('xref.build'), onPressed: onPressed, icon: icon, label: label)
        : OutlinedButton.icon(key: const Key('xref.build'), onPressed: onPressed, icon: icon, label: label);
    return scanning ? AppTooltip(message: l10n.xrefBusy, child: button) : button;
  }
}
