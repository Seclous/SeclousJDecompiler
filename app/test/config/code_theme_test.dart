import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/theme.dart';

/// WCAG 2.x contrast ratio.
double contrast(Color a, Color b) {
  double luminance(Color c) {
    double channel(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
  }

  final (la, lb) = (luminance(a), luminance(b));
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final (name, theme) in [('light', AppTheme.light), ('dark', AppTheme.dark)]) {
    test('code viewer colors are readable on the $name surface (WCAG 1.4.3, >= 4.5:1)', () {
      final code = theme.extension<CodeTheme>()!;
      final surface = theme.colorScheme.surface;
      final colors = {
        'keyword': code.keyword,
        'type': code.typeName,
        'string': code.string,
        'number': code.number,
        'comment': code.comment,
        'annotation': code.annotation,
        'lineNumber': code.lineNumber,
      };
      // Also on a revealed (highlighted) line.
      final highlighted = Color.alphaBlend(code.revealHighlight, surface);
      for (final MapEntry(:key, :value) in {...colors, 'text': code.textStyle.color!}.entries) {
        expect(contrast(value, surface), greaterThanOrEqualTo(4.5), reason: key);
        expect(contrast(value, highlighted), greaterThanOrEqualTo(4.5), reason: '$key on a revealed line');
      }
    });
  }

  test('CodeTheme copyWith and lerp', () {
    final light = AppTheme.light.extension<CodeTheme>()!;
    final dark = AppTheme.dark.extension<CodeTheme>()!;
    expect(light.copyWith().keyword, light.keyword);
    expect(light.copyWith(keyword: const Color(0xFF000000)).keyword, const Color(0xFF000000));
    expect(light.lerp(dark, 1).string, dark.string);
    expect(light.lerp(null, 0.5), same(light));
  });
}
