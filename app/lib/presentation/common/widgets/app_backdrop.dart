import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';

/// The seclous.com hexagon background (animated GIF, bundled) drawn semi-transparent behind [child],
/// above the scaffold background. The image is turned into a mask of its shading in the theme's
/// [BackdropTheme.tint], so it reads dark on the light theme and light on the dark theme.
final class AppBackdrop extends StatelessWidget {
  final Widget child;

  const AppBackdrop({super.key, required this.child});

  /// Color matrix: RGB = [tint], alpha = strength × (1 − luminance − floor) (offsets in 0..255).
  @visibleForTesting
  static List<double> matrixFor(BackdropTheme theme) {
    final s = theme.strength;
    final tint = theme.tint;
    return [
      0, 0, 0, 0, tint.r * 255, //
      0, 0, 0, 0, tint.g * 255,
      0, 0, 0, 0, tint.b * 255,
      -s * 0.2126, -s * 0.7152, -s * 0.0722, 0, s * 255 * (1 - Styling.backdropLuminanceFloor),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final backdrop = Theme.of(context).extension<BackdropTheme>()!;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Decorative only: no hit testing, no semantics; own layer so the animation doesn't repaint the content.
        IgnorePointer(
          child: RepaintBoundary(
            child: ColorFiltered(
              colorFilter: ColorFilter.matrix(matrixFor(backdrop)),
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: Styling.backdropBlurSigma, sigmaY: Styling.backdropBlurSigma),
                child: Image.asset(
                  Styling.backdropAsset,
                  key: const Key('appBackdrop.image'),
                  // Like the website: `background-size: cover; background-position: left top`.
                  fit: BoxFit.cover,
                  alignment: Alignment.topLeft,
                  excludeFromSemantics: true,
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
