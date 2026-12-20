import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_theme.dart';
import 'playing_chord.dart';
import 'song_progressions.dart';

/// "1-6-2-5 · Turnaround": the chords that the song repeats in the part playing now, between the two
/// times under the seek bar. That room is free in every style, so the chords never move for it. Left
/// out where the song has none and where it does not fit on one line.
class ChordProgressionLine extends ConsumerWidget {
  const ChordProgressionLine({super.key, required this.songId});

  final int songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final times = ref.watch(progressionTimesProvider(songId));
    final progression = ref.watch(
      playingChordStartProvider(songId).select((start) => start == null ? null : times?.at(start)),
    );
    if (progression == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return _OnlyIfItFits(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        child: Text(
          progression.line(l10n),
          semanticsLabel: progression.spoken(l10n),
          maxLines: 1,
          softWrap: false,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
        ),
      ),
    );
  }
}

/// [child] in the middle, or nothing at all when it is wider than its place.
class _OnlyIfItFits extends SingleChildRenderObjectWidget {
  const _OnlyIfItFits({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderOnlyIfItFits();
}

class _RenderOnlyIfItFits extends RenderShiftedBox {
  _RenderOnlyIfItFits() : super(null);

  bool _fits = false;

  @override
  void performLayout() {
    final child = this.child!..layout(const BoxConstraints(), parentUsesSize: true);
    _fits = child.size.width <= constraints.maxWidth;
    size = constraints.constrain(Size(constraints.maxWidth, _fits ? child.size.height : 0));
    (child.parentData! as BoxParentData).offset = Offset((size.width - child.size.width) / 2, 0);
    markNeedsSemanticsUpdate();
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final wanted = child!.getDryLayout(const BoxConstraints());
    final fits = wanted.width <= constraints.maxWidth;
    return constraints.constrain(Size(constraints.maxWidth, fits ? wanted.height : 0));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_fits) super.paint(context, offset);
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    if (_fits) super.visitChildrenForSemantics(visitor);
  }
}
