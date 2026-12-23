import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_theme.dart';
import 'playing_chord.dart';
import 'song_progressions.dart';

/// "1-6-2-5 · Turnaround": the chords that the song repeats in the part playing now, between the two
/// times under the seek bar. That room is free in every style, so the chords never move for it. Where it
/// does not fit on one line, the name goes first, then the whole line.
class ChordProgressionLine extends ConsumerWidget {
  const ChordProgressionLine({super.key, required this.songId});

  final int songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final times = ref.watch(progressionTimesProvider(songId));
    final progression = ref.watch(
      playingChordStartProvider(songId).select((start) => start == null ? null : times?.at(start)),
    );
    final stepNumbers = ref.watch(songStepNumbersProvider(songId));
    if (progression == null || stepNumbers == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final style = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: context.colors.onSurfaceVariant);
    return _FirstThatFits(
      children: [
        // The screen reader says the name in both.
        for (final text in {progression.line(l10n, stepNumbers), progression.numbers(stepNumbers)})
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Text(
              text,
              semanticsLabel: progression.spoken(l10n, stepNumbers),
              maxLines: 1,
              softWrap: false,
              style: style,
            ),
          ),
      ],
    );
  }
}

/// The first of its children that is not wider than its place, in the middle; nothing when all are.
class _FirstThatFits extends MultiChildRenderObjectWidget {
  const _FirstThatFits({required super.children});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderFirstThatFits();
}

class _FitParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderFirstThatFits extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _FitParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _FitParentData> {
  RenderBox? _shown;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _FitParentData) child.parentData = _FitParentData();
  }

  @override
  void performLayout() {
    _shown = null;
    for (final child in getChildrenAsList()) {
      child.layout(const BoxConstraints(), parentUsesSize: true);
      if (child.size.width <= constraints.maxWidth) _shown ??= child;
    }
    final shown = _shown;
    size = constraints.constrain(Size(constraints.maxWidth, shown?.size.height ?? 0));
    if (shown != null) {
      _dataOf(shown).offset = Offset((size.width - shown.size.width) / 2, 0);
    }
    markNeedsSemanticsUpdate();
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final height = getChildrenAsList()
        .map((child) => child.getDryLayout(const BoxConstraints()))
        .where((wanted) => wanted.width <= constraints.maxWidth)
        .firstOrNull
        ?.height;
    return constraints.constrain(Size(constraints.maxWidth, height ?? 0));
  }

  static _FitParentData _dataOf(RenderBox child) => child.parentData! as _FitParentData;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_shown case final shown?) context.paintChild(shown, offset + _dataOf(shown).offset);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final shown = _shown;
    if (shown == null) return false;
    return result.addWithPaintOffset(
      offset: _dataOf(shown).offset,
      position: position,
      hitTest: (result, position) => shown.hitTest(result, position: position),
    );
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    if (_shown case final shown?) visitor(shown);
  }
}
