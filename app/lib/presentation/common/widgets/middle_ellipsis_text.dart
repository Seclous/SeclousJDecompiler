import 'package:material_ui/material_ui.dart';
import 'package:seclous_jdecompiler/presentation/common/widgets/popup_owner.dart';

/// Single-line text that is shortened in the middle when it doesn't fit (`/opt/app.ear!/…/core.jar`),
/// with the full value in a tooltip (UI guidelines §3).
final class MiddleEllipsisText extends StatelessWidget {
  final String text;
  final TextStyle? style;

  const MiddleEllipsisText(this.text, {this.style, super.key});

  /// The longest `head…tail` form of [text] that fits [maxWidth] with [style] (tail gets the larger half).
  static String shorten(String text, double maxWidth, TextStyle? style, TextScaler scaler, TextDirection direction) {
    double width(String s) {
      final painter = TextPainter(
        text: TextSpan(text: s, style: style),
        maxLines: 1,
        textDirection: direction,
        textScaler: scaler,
      )..layout();
      final w = painter.width;
      painter.dispose();
      return w;
    }

    if (width(text) <= maxWidth) return text;
    var low = 0;
    var high = text.length;
    var best = '…';
    while (low <= high) {
      final keep = (low + high) ~/ 2;
      final head = keep ~/ 2;
      final candidate = '${text.substring(0, head)}…${text.substring(text.length - (keep - head))}';
      if (width(candidate) <= maxWidth) {
        best = candidate;
        low = keep + 1;
      } else {
        high = keep - 1;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final effective = DefaultTextStyle.of(context).style.merge(style);
    return LayoutBuilder(
      builder: (context, constraints) {
        final shown = constraints.maxWidth.isFinite
            ? shorten(
                text,
                constraints.maxWidth,
                effective,
                MediaQuery.textScalerOf(context),
                Directionality.of(context),
              )
            : text;
        final label = Text(shown, style: style, maxLines: 1, softWrap: false, overflow: TextOverflow.clip);
        return shown == text ? label : AppTooltip(message: text, child: label);
      },
    );
  }
}
