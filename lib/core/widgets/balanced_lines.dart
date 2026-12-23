import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Makes [child]'s text lines about equally long, as `BalancedText` does (CSS `text-wrap: balance`),
/// for a text that has more than words in it, such as a drawn sign.
class BalancedLines extends SingleChildRenderObjectWidget {
  const BalancedLines({super.key, required Widget super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBalancedLines();
}

class _RenderBalancedLines extends RenderProxyBox {
  static const double _precision = 1;

  BoxConstraints _balanced(BoxConstraints constraints) {
    final child = this.child;
    if (child == null || !constraints.hasBoundedWidth) return constraints;
    final height = child.getMaxIntrinsicHeight(constraints.maxWidth);
    var tooNarrow = 0.0;
    var wideEnough = constraints.maxWidth;
    // Never narrower than the longest word.
    final longestWord = child.getMinIntrinsicWidth(double.infinity);
    while (wideEnough - tooNarrow > _precision) {
      final width = (tooNarrow + wideEnough) / 2;
      final fits = width >= longestWord && child.getMaxIntrinsicHeight(width) <= height;
      fits ? wideEnough = width : tooNarrow = width;
    }
    return BoxConstraints(maxWidth: wideEnough);
  }

  @override
  void performLayout() {
    child!.layout(_balanced(constraints), parentUsesSize: true);
    size = constraints.constrain(child!.size);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(child!.getDryLayout(_balanced(constraints)));
}
