import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/app_backdrop.dart';

import '../../../helpers/pump_app.dart';

void main() {
  for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('draws the tinted hexagon image behind its child in ${themeMode.name}', (tester) async {
      var taps = 0;
      await tester.pumpScreen(
        Scaffold(
          body: AppBackdrop(
            child: Center(
              child: TextButton(onPressed: () => taps++, child: const Text('content')),
            ),
          ),
        ),
        themeMode: themeMode,
      );

      final image = tester.widget<Image>(find.byKey(const Key('appBackdrop.image')));
      expect((image.image as AssetImage).assetName, Styling.backdropAsset);
      expect(image.excludeFromSemantics, isTrue);

      final theme = Theme.of(tester.element(find.text('content')));
      final backdrop = theme.extension<BackdropTheme>()!;
      final filter = tester.widget<ColorFiltered>(
        find.ancestor(of: find.byKey(const Key('appBackdrop.image')), matching: find.byType(ColorFiltered)),
      );
      expect(filter.colorFilter, ColorFilter.matrix(AppBackdrop.matrixFor(backdrop)));
      expect(backdrop.tint, theme.colorScheme.onSurface);
      // Soft edges: the image is blurred before it is tinted.
      expect(find.descendant(of: find.byWidget(filter), matching: find.byType(ImageFiltered)), findsOneWidget);

      // The backdrop is decorative: the content above it stays interactive.
      await tester.tap(find.text('content'));
      expect(taps, 1);
      expect(tester.takeException(), isNull);
    });
  }

  test('matrix maps white to transparent and grey shading to the tint', () {
    const theme = BackdropTheme(tint: Color(0xFF1A2234), strength: 2);
    final m = AppBackdrop.matrixFor(theme);

    double alphaFor(double grey) => (m[15] + m[16] + m[17]) * grey + m[19];

    expect(m.sublist(0, 4), everyElement(0));
    expect(m[4], closeTo(0x1A, 1e-9));
    expect(alphaFor(255), lessThan(0)); // white → clamped to transparent
    expect(alphaFor(200), closeTo(2 * (255 - 200) - 2 * 255 * Styling.backdropLuminanceFloor, 1e-6));
  });

  test('BackdropTheme lerps and copies', () {
    const a = BackdropTheme(tint: Color(0xFF000000), strength: 1);
    const b = BackdropTheme(tint: Color(0xFFFFFFFF), strength: 3);

    expect(a.lerp(b, 0.5).strength, 2);
    expect(a.lerp(null, 0.5), same(a));
    expect(a.copyWith(strength: 5).strength, 5);
    expect(a.copyWith().tint, a.tint);
  });
}
