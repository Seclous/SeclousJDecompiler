import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/config/constants.dart';
import 'package:seclous_jdecompiler/config/theme.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/code_scroll_view.dart';

/// Virtualized hex dump (UI guidelines §4): offset, 16 bytes in hex, printable ASCII.
/// Only the visible lines are built, so megabytes of data scroll smoothly.
final class HexView extends StatelessWidget {
  static const bytesPerLine = 16;

  final Uint8List bytes;

  const HexView({required this.bytes, super.key});

  /// One line of the dump: `00000010  41 42 …  |AB…|`.
  static String line(Uint8List bytes, int lineIndex) {
    final start = lineIndex * bytesPerLine;
    final end = (start + bytesPerLine).clamp(0, bytes.length);
    final hex = StringBuffer();
    final ascii = StringBuffer();
    for (var i = start; i < start + bytesPerLine; i++) {
      if (i == start + 8) hex.write(' ');
      if (i < end) {
        final b = bytes[i];
        hex.write('${b.toRadixString(16).padLeft(2, '0')} ');
        ascii.writeCharCode(b >= 0x20 && b < 0x7F ? b : 0x2E);
      } else {
        hex.write('   ');
      }
    }
    return '${start.toRadixString(16).padLeft(8, '0')}  $hex |$ascii|';
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).extension<CodeTheme>()!.textStyle.copyWith(fontSize: 12);
    final lineCount = (bytes.length + bytesPerLine - 1) ~/ bytesPerLine;
    final textScaler = MediaQuery.textScalerOf(context);
    return SelectionArea(
      child: CodeScrollView(
        horizontalKey: const Key('hexView.hscroll'),
        // Every line has the same length: measuring one (a full one) is enough.
        contentWidth: CodeScrollView.linesWidth(context, [line(Uint8List(bytesPerLine), 0)], style) + 2 * Spacing.m,
        builder: (context, vertical) => ListView.builder(
          key: const Key('hexView'),
          controller: vertical,
          padding: const EdgeInsets.all(Spacing.m),
          itemCount: lineCount,
          itemExtent: textScaler.scale(style.fontSize ?? 12) * (style.height ?? 1.4),
          itemBuilder: (context, index) => Text(line(bytes, index), style: style, maxLines: 1, softWrap: false),
        ),
      ),
    );
  }
}
