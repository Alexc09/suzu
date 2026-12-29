import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_dimensions.dart';
import 'fading_scroll_edges.dart';
import 'list_scrollbar.dart';

/// Where the parts of a sheet go. [head] and [pinned] stay above the scrolling [child], and
/// [footer] (the buttons) stays below it.
///
/// With little height (sideways with the keyboard open, or very large text) everything but the
/// buttons scrolls as one, so the field being typed in and the buttons are both in view.
class SheetLayout extends StatefulWidget {
  const SheetLayout({
    super.key,
    required this.head,
    required this.child,
    this.pinned,
    this.footer,
    this.hasFadingTop = true,
    this.keepsEndInView = false,
  });

  final Widget head;
  final Widget? pinned;
  final Widget child;
  final Widget? footer;

  /// The content fades out under [head] instead of stopping at a line.
  final bool hasFadingTop;

  /// While everything scrolls, it starts at the end: for a form with its field last.
  final bool keepsEndInView;

  /// Design `.sheet-body { padding-bottom: 16px }`.
  static const double bodyBottom = AppSpacing.lg;

  /// Design `.sheet-actions { padding: 16px 16px 4px }`, then [bodyBottom] (the actions sit inside
  /// `.sheet-body`).
  static const EdgeInsets footerPadding = EdgeInsets.fromLTRB(
    AppSpacing.lg,
    AppSpacing.lg,
    AppSpacing.lg,
    AppSpacing.xs + bodyBottom,
  );

  static const EdgeInsets _lowFooterPadding = EdgeInsets.fromLTRB(
    AppSpacing.lg,
    AppSpacing.sm,
    AppSpacing.lg,
    0,
  );

  /// Below this height, times the text size, the whole sheet scrolls.
  static const double _lowHeight = 240;

  /// Above this text size a title and its whole intro can fill the sheet, so they scroll too.
  static const double largestPinnedTextScale = 1.3;

  @override
  State<SheetLayout> createState() => _SheetLayoutState();
}

class _SheetLayoutState extends State<SheetLayout> {
  // A text field keeps its words, focus and keyboard when it moves between the two layouts.
  final GlobalKey _pinnedKey = GlobalKey();
  final GlobalKey _childKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    const measure = 16.0;
    final textScale = MediaQuery.textScalerOf(context).scale(measure) / measure;
    final lowHeight = SheetLayout._lowHeight * math.max(1, textScale);
    final footer = widget.footer;
    final pinned = widget.pinned == null
        ? null
        : KeyedSubtree(key: _pinnedKey, child: widget.pinned!);
    final child = Padding(
      // With a footer the body's bottom padding goes under the buttons instead.
      padding: EdgeInsets.only(bottom: footer == null ? SheetLayout.bodyBottom : 0),
      child: KeyedSubtree(key: _childKey, child: widget.child),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isLow = constraints.maxHeight < lowHeight;
          final scrollsWhole = isLow || textScale > SheetLayout.largestPinnedTextScale;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!scrollsWhole) ...[widget.head, ?pinned],
              Flexible(
                // Around the fade, or the thumb would fade at the edges too.
                child: ListScrollbar(
                  child: FadingScrollEdges(
                    hasTop: widget.hasFadingTop && !scrollsWhole,
                    hasBottom: footer != null && !isLow,
                    child: SingleChildScrollView(
                      reverse: isLow && widget.keepsEndInView,
                      child: scrollsWhole
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [widget.head, ?pinned, child],
                            )
                          : child,
                    ),
                  ),
                ),
              ),
              if (footer != null)
                Padding(
                  padding: isLow ? SheetLayout._lowFooterPadding : SheetLayout.footerPadding,
                  child: footer,
                ),
            ],
          );
        },
      ),
    );
  }
}
