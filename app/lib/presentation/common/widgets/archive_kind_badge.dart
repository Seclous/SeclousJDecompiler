import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';

/// Small letter badge for an archive kind (`J` jar, `W` war, `E` ear, `M` jmod, `Z` other) — the
/// letter carries the meaning, the color only supports it.
final class ArchiveKindBadge extends StatelessWidget {
  final String kind;
  final double size;

  const ArchiveKindBadge({required this.kind, this.size = 18, super.key});

  static String letterOf(String kind) => switch (kind) {
    'jar' => 'J',
    'war' => 'W',
    'ear' => 'E',
    'jmod' => 'M',
    'aar' => 'A',
    _ => 'Z',
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppTooltip(
      message: kind.toUpperCase(),
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: scheme.secondary, borderRadius: BorderRadius.circular(4)),
        child: Text(
          letterOf(kind),
          style: TextStyle(color: scheme.onSecondary, fontSize: size * 0.6, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
