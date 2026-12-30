import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/chord_sign.dart';
import '../../../core/widgets/chord_sign_text.dart';
import '../../../core/widgets/focus_only_overlay.dart';
import '../../../core/widgets/min_touch_target.dart';
import '../../../data/chords/own_progressions_repository.dart' show allProgressionsProvider;
import 'chord_progression_sheet.dart';
import 'playing_chord.dart';
import 'song_detection.dart';
import 'song_progressions.dart';

/// "1-6-2-5 · Turnaround": the chords that the song repeats, between the two times under the seek bar,
/// all through the song (user, 2026-12-27; of the other model's chords when only those have one): the progression playing now, and in a part without one the
/// last that played. That room is free in every style, so the chords never move for it. Where it does
/// not fit on one line, the name goes first, then the whole line. A tap opens the sheet
/// "Chord progression" with all of them. Numbers that count from another key than the song's have it
/// behind them: "1-6-2-5 · Turnaround (in F major)".
class ChordProgressionLine extends ConsumerWidget {
  const ChordProgressionLine({super.key, required this.songId});

  final int songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final job = ref.watch(progressionLineJobProvider(songId));
    if (job == null) return const SizedBox.shrink();
    final times = ref.watch(progressionTimesProvider(job));
    final progression = ref.watch(
      playingChordStartProvider(
        songId,
      ).select((start) => start == null ? null : times?.nearest(start)),
    );
    final stepNumbers = ref.watch(songStepNumbersProvider(job));
    if (progression == null || stepNumbers == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final all = ref.watch(allProgressionsProvider);
    final otherKey = progression.otherKey(stepNumbers, heldBy: ref.watch(chordsHeldByProvider));
    final spoken = progression.spoken(l10n, stepNumbers, all, otherKey: otherKey);
    return _FirstThatFits(
      children: [
        // The screen reader says the name in both.
        for (final text in {
          withKey(l10n, progression.line(l10n, stepNumbers, all), otherKey),
          withKey(l10n, progression.numbers(stepNumbers), otherKey),
          progression.numbers(stepNumbers),
        })
          _LineButton(
            text: text,
            spoken: spoken,
            onTap: () => showChordProgressionSheet(context, songId),
          ),
      ],
    );
  }
}

/// "1-6-2-5 · Turnaround" and the arrow of what opens (`.seek-prog.tap`).
class _LineButton extends StatelessWidget {
  const _LineButton({required this.text, required this.spoken, required this.onTap});

  final String text;
  final String spoken;
  final VoidCallback onTap;

  static const double _arrowSize = 16;
  static const double _arrowGap = 2;
  static const BorderRadius _corners = BorderRadius.all(Radius.circular(6));

  /// The room between the seek bar's touch area and the player's buttons: 48 would take away half of
  /// one of them.
  static const double _touchHeight = 32;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MinTouchTarget(
      minHeight: _touchHeight,
      child: Semantics(
        button: true,
        label: spoken,
        onTap: onTap,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: _corners,
          overlayColor: focusOnlyOverlay(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: _arrowGap,
              children: [
                _words(context, colors.onSurface),
                Icon(AppIcons.expandMore, size: _arrowSize, color: colors.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// [text], with a ♭ or ♯ in it drawn.
  Widget _words(BuildContext context, Color color) {
    final style = Theme.of(context).textTheme.bodySmall!.copyWith(color: color);
    if (!ChordSign.partsOf(text).any((part) => ChordSign.of(part) != null)) {
      return Text(text, maxLines: 1, softWrap: false, style: style);
    }
    final size = MediaQuery.textScalerOf(context).scale(style.fontSize!);
    return Text.rich(
      TextSpan(
        children: chordTextSpans(text, size: size, color: color),
      ),
      maxLines: 1,
      softWrap: false,
      style: style.copyWith(fontSize: size),
      textScaler: TextScaler.noScaling,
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

  /// The children that do not show have no place, also for [MinTouchTargetArea].
  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      identical(child, _shown) ? super.applyPaintTransform(child, transform) : transform.setZero();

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
