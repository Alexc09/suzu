import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_motion.dart';

/// Scrolls its list just far enough that [child] is not under the bars at the bottom (the small
/// player, the tabs) when it comes up there. A row added after the last one, in a list scrolled to
/// its end, would else start below that end. Only when it comes up, and only if [isNew]: the user
/// may scroll it away afterwards.
class ScrollsClearOfBars extends StatefulWidget {
  const ScrollsClearOfBars({super.key, required this.isNew, required this.child});

  final bool isNew;
  final Widget child;

  @override
  State<ScrollsClearOfBars> createState() => _ScrollsClearOfBarsState();
}

class _ScrollsClearOfBarsState extends State<ScrollsClearOfBars> {
  @override
  void initState() {
    super.initState();
    if (widget.isNew) WidgetsBinding.instance.addPostFrameCallback((_) => _scrollClear());
  }

  void _scrollClear() {
    if (!mounted) return;
    final scrollable = Scrollable.maybeOf(context);
    final row = context.findRenderObject();
    final list = scrollable?.context.findRenderObject();
    if (row is! RenderBox || !row.hasSize || list is! RenderBox || !list.hasSize) return;
    final rowBottom = row.localToGlobal(Offset(0, row.size.height)).dy;
    final listBottom = list.localToGlobal(Offset(0, list.size.height)).dy;
    final hidden = rowBottom - (listBottom - MediaQuery.paddingOf(scrollable!.context).bottom);
    if (hidden <= 0) return;
    final position = scrollable.position;
    final target = min(position.pixels + hidden, position.maxScrollExtent);
    if (target <= position.pixels) return;
    if (AppMotion.isReduced(context)) return position.jumpTo(target);
    unawaited(
      position.animateTo(
        target,
        duration: AppMotion.standard.settleDuration,
        curve: AppMotion.standard.curve,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
