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
    final hidden = scrollable == null ? null : _partUnderBars(context, scrollable);
    if (hidden == null || hidden <= 0) return;
    final position = scrollable!.position;
    final target = min(position.pixels + hidden, position.maxScrollExtent);
    if (target > position.pixels) _scroll(scrollable, target);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Call when Undo is tapped in the strip of [context]: when it is its list's last row, the list
/// scrolls to its new end once the song's row is back, so that this does not stay under the bars.
/// That may take a while, as Android can ask first. A list that the user scrolls back meanwhile
/// stays where it is.
void staysAtEndWhenRowIsBack(BuildContext context) {
  final scrollable = Scrollable.maybeOf(context);
  if (scrollable == null || !_isLastRow(context, scrollable)) return;
  var end = scrollable.position.maxScrollExtent;
  var place = scrollable.position.pixels;
  // Looks only in frames that come anyway.
  void look(Duration _) {
    if (!scrollable.mounted) return;
    final position = scrollable.position;
    // Without the strip the list is shorter, which alone can move it.
    if (position.pixels < min(place, position.maxScrollExtent) - _tolerance) return;
    if (position.maxScrollExtent > end + _tolerance) {
      return _scroll(scrollable, position.maxScrollExtent);
    }
    end = position.maxScrollExtent;
    place = position.pixels;
    WidgetsBinding.instance.addPostFrameCallback(look);
  }

  WidgetsBinding.instance.addPostFrameCallback(look);
}

/// Whether nothing but some space comes after the row of [context]. The list need not be at its end:
/// [ScrollsClearOfBars] stops as soon as the row is in sight.
bool _isLastRow(BuildContext context, ScrollableState scrollable) {
  final hidden = _partUnderBars(context, scrollable);
  final row = context.findRenderObject();
  if (hidden == null || row is! RenderBox) return false;
  return scrollable.position.extentAfter - hidden < row.size.height;
}

/// How far the row of [context] reaches under the bars at the bottom of its list; negative when it
/// ends above them.
double? _partUnderBars(BuildContext context, ScrollableState scrollable) {
  final row = context.findRenderObject();
  final list = scrollable.context.findRenderObject();
  if (row is! RenderBox || !row.hasSize || list is! RenderBox || !list.hasSize) return null;
  final rowBottom = row.localToGlobal(Offset(0, row.size.height)).dy;
  final listBottom = list.localToGlobal(Offset(0, list.size.height)).dy;
  return rowBottom - (listBottom - MediaQuery.paddingOf(scrollable.context).bottom);
}

const double _tolerance = 1;

void _scroll(ScrollableState scrollable, double target) {
  if (AppMotion.isReduced(scrollable.context)) return scrollable.position.jumpTo(target);
  unawaited(
    scrollable.position.animateTo(
      target,
      duration: AppMotion.standard.settleDuration,
      curve: AppMotion.standard.curve,
    ),
  );
}
