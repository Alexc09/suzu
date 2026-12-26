import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/keeps_its_room.dart';
import 'big_chord_moment.dart';
import 'chord_colors.dart';
import 'chord_moment.dart';
import 'chord_shape_view.dart';
import 'next_chord_count.dart';

/// Upright: the next chord beside the chord now, with its shape under it.
class NextChordTile extends StatelessWidget {
  const NextChordTile(this.parts, {super.key, this.hasShape = true, this.fillsHeight = true});

  final BigChordMoment parts;
  final bool hasShape;

  /// False beside the piano's name: as high as its parts.
  final bool fillsHeight;

  static const double _shapeMaxHeight = 130;
  static const double _keysHeight = 32;
  static const EdgeInsets _padding = EdgeInsets.symmetric(vertical: 10, horizontal: 8);
  static const EdgeInsets _tightPadding = EdgeInsets.symmetric(vertical: 6, horizontal: 8);
  static const double _tightCountGap = 2;

  @override
  Widget build(BuildContext context) {
    final tile = _tile(context);
    final first = BigChordMoment(
      chords: parts.chords,
      song: parts.song,
      index: 0,
      sizes: parts.sizes,
    );
    if (fillsHeight || parts.next != null || first.next == null) return tile;
    // At the end of the song the tile keeps its height, so that the keys below don't move.
    return Stack(
      alignment: Alignment.center,
      children: [
        KeepsItsRoom(
          isVisible: false,
          child: NextChordTile(first, hasShape: hasShape, fillsHeight: false),
        ),
        tile,
      ],
    );
  }

  Widget _tile(BuildContext context) {
    final next = parts.next;
    final isTight = parts.sizes.isNextTight;
    final small = AppChordsText.note;
    return NextChordFrame(
      moment: parts,
      padding: isTight ? _tightPadding : _padding,
      child: next == null
          ? const SizedBox.shrink()
          : Column(
              mainAxisSize: fillsHeight ? MainAxisSize.max : MainAxisSize.min,
              spacing: isTight ? 1 : AppSpacing.xs,
              children: [
                Text(
                  AppLocalizations.of(context).chordsNext,
                  style: (isTight ? small : AppChordsText.label).copyWith(
                    color: ChordColors.of(context).pale,
                  ),
                ),
                _NextName(parts),
                if (fillsHeight)
                  Expanded(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: _shapeMaxHeight),
                        child: HeldShape(
                          chords: parts.chords,
                          item: next,
                          size: ChordShapeSize.small,
                        ),
                      ),
                    ),
                  )
                else if (hasShape)
                  SizedBox(
                    height: _keysHeight,
                    width: double.infinity,
                    child: HeldShape(chords: parts.chords, item: next, size: ChordShapeSize.small),
                  ),
                NextChordCount(
                  timeline: parts.chords.timeline,
                  song: parts.song,
                  index: parts.index,
                  gap: isTight ? _tightCountGap : 6,
                  style: isTight ? small.copyWith(fontWeight: FontWeight.w600) : null,
                ),
              ],
            ),
    );
  }
}

/// With large text: the next chord across the width.
class WideNextChordTile extends StatelessWidget {
  const WideNextChordTile(this.parts, {super.key});

  final BigChordMoment parts;

  static const double _shapeWidth = 64;
  static const double _shapeHeight = 76;
  static const double _gap = 10;

  @override
  Widget build(BuildContext context) {
    final next = parts.next;
    return NextChordFrame(
      moment: parts,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm, horizontal: AppSpacing.md),
      child: next == null
          ? const SizedBox.shrink()
          : Row(
              spacing: _gap,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _NextLabel(),
                      _NextName(parts, alignment: Alignment.centerLeft),
                    ],
                  ),
                ),
                Flexible(
                  child: NextChordCount(
                    timeline: parts.chords.timeline,
                    song: parts.song,
                    index: parts.index,
                  ),
                ),
                if (!parts.chords.settings.isOverview)
                  SizedBox(
                    width: _shapeWidth,
                    height: _shapeHeight,
                    child: HeldShape(chords: parts.chords, item: next, size: ChordShapeSize.small),
                  ),
              ],
            ),
    );
  }
}

/// Big letters: the next chord across the width, in large letters too. Also in landscape on a very low
/// phone.
class LettersNextChordTile extends StatelessWidget {
  const LettersNextChordTile(this.parts, {super.key, required this.minHeight});

  final BigChordMoment parts;
  final double minHeight;

  static const double usualMinHeight = 88;
  static const double lowMinHeight = 64;
  static const double _gap = 12;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: minHeight),
    child: NextChordFrame(
      moment: parts,
      padding: EdgeInsets.symmetric(
        vertical: minHeight < usualMinHeight ? AppSpacing.xs : AppSpacing.sm,
        horizontal: AppSpacing.lg,
      ),
      child: parts.next == null
          ? const SizedBox.shrink()
          : Row(
              spacing: _gap,
              children: [
                const _NextLabel(),
                Expanded(child: _NextName(parts, alignment: Alignment.centerLeft)),
                NextChordCount(
                  timeline: parts.chords.timeline,
                  song: parts.song,
                  index: parts.index,
                ),
              ],
            ),
    ),
  );
}

/// Landscape: the words at the left, the shape at the right.
class LandscapeNextChordTile extends StatelessWidget {
  const LandscapeNextChordTile(this.parts, {super.key});

  final BigChordMoment parts;

  static const double _gap = 12;

  @override
  Widget build(BuildContext context) {
    final next = parts.next;
    return NextChordFrame(
      moment: parts,
      padding: EdgeInsets.symmetric(
        vertical: parts.sizes.isNextTight ? AppSpacing.xs : AppSpacing.sm,
        horizontal: AppSpacing.lg,
      ),
      child: next == null
          ? const SizedBox.shrink()
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: _gap,
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const _NextLabel(),
                      _NextName(parts),
                      NextChordCount(
                        timeline: parts.chords.timeline,
                        song: parts.song,
                        index: parts.index,
                      ),
                    ],
                  ),
                ),
                if (!parts.chords.settings.isOverview)
                  Expanded(
                    child: HeldShape(chords: parts.chords, item: next, size: ChordShapeSize.small),
                  ),
              ],
            ),
    );
  }
}

class _NextName extends StatelessWidget {
  const _NextName(this.parts, {this.alignment = Alignment.center});

  final BigChordMoment parts;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => ItemName(
    chords: parts.chords,
    item: parts.next!,
    size: parts.sizes.next,
    height: parts.sizes.nextHeight,
    noChordStyle: AppChordsText.nextNoChord,
    color: ChordColors.of(context).pale,
    alignment: alignment,
    canShorten: true,
  );
}

class _NextLabel extends StatelessWidget {
  const _NextLabel();

  @override
  Widget build(BuildContext context) => Text(
    AppLocalizations.of(context).chordsNext,
    style: AppChordsText.label.copyWith(color: ChordColors.of(context).pale),
  );
}
