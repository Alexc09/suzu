import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/format/duration_format.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/chords/chord_names.dart';
import '../../../data/chords/chord_timeline.dart';
import 'chord_colors.dart';
import 'chord_name_text.dart';
import 'spoken_chord.dart';

enum ChordStripPlace { past, now, coming }

/// One chord of the strip. The gap after it is part of its tap area.
class ChordStripBlock extends StatelessWidget {
  const ChordStripBlock({
    super.key,
    required this.item,
    required this.names,
    required this.place,
    required this.isLargeText,
    required this.passedX,
    required this.position,
    required this.onTap,
  });

  final TimelineChord item;

  /// The full name first, then shorter ones; empty: no chord.
  final List<ChordName> names;
  final ChordStripPlace place;
  final bool isLargeText;

  /// How much of the block is left of the line.
  final ValueGetter<double> passedX;
  final ValueListenable<Duration> position;
  final VoidCallback onTap;

  static const double height = 56;
  static const double _gap = 4;
  static const double _namePadding = 10;
  static const double _shortNamePadding = 3;
  static const double _smallestName = 12;
  static const double _largestName = 20;
  static const double _largeTextSmallestName = 16;
  static const double _largeTextLargestName = 30;

  /// "No chord" is smaller than a name.
  static const double _noChordShare = 0.7;

  /// About the width of a letter, as a share of its size.
  static const double _letterWidth = 0.6;

  /// Shorter than this many beats, "No chord" is only a dash.
  static const double _noChordWordsBeats = 2;
  static const String _noChordDash = '–';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = context.colors;
    final colors = ChordColors.of(context);
    final isNow = place == ChordStripPlace.now;
    final isNoChord = names.isEmpty;
    final ink = isNoChord
        ? (isNow ? colors.text : colors.pale)
        : switch (place) {
            ChordStripPlace.now => scheme.onPrimary,
            ChordStripPlace.past => colors.pale,
            ChordStripPlace.coming => colors.text,
          };
    return Semantics(
      button: true,
      selected: isNow,
      label: l10n.chordsJumpTo(
        spokenChord(l10n, names.firstOrNull),
        formatSongDuration(item.chord.start),
      ),
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(right: _gap),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.chordBox),
              color: isNoChord
                  ? null
                  : switch (place) {
                      ChordStripPlace.now => scheme.primary,
                      ChordStripPlace.past => colors.tile,
                      ChordStripPlace.coming => colors.block,
                    },
              border: isNoChord
                  ? Border.all(
                      color: isNow ? scheme.primary : colors.noChordOutline,
                      width: isNow ? 2 : 1,
                    )
                  : null,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) => _name(
                isNoChord
                    ? [item.beats > _noChordWordsBeats ? l10n.chordsNoChord : _noChordDash]
                    : [for (final name in names) name.root + name.rest],
                ink,
                constraints.maxWidth,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The first of [texts] that can be read; the last if none can.
  Widget _name(List<String> texts, Color ink, double width) {
    final isShort = item.beats <= 1;
    final padding = isShort ? _shortNamePadding : _namePadding;
    final room = max(0.0, width - 2 * padding);
    final largest =
        (isLargeText ? _largeTextLargestName : _largestName) * (names.isEmpty ? _noChordShare : 1);
    final smallest = isLargeText ? _largeTextSmallestName : _smallestName;
    final text = texts.firstWhere(
      (text) => text.length * _letterWidth * smallest <= room,
      orElse: () => texts.last,
    );
    final size = max(smallest, min(largest, room / (text.length * _letterWidth)));
    final words = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text.rich(
        TextSpan(
          children: chordTextSpans(text, size: size, color: ink),
        ),
        style: AppChordsText.stripName(size).copyWith(color: ink),
        textScaler: TextScaler.noScaling,
        maxLines: 1,
        softWrap: false,
      ),
    );
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: padding),
      child: isShort
          ? Center(child: words)
          : CustomSingleChildLayout(
              delegate: _BesideLine(
                passedX: place == ChordStripPlace.now ? passedX : null,
                position: position,
              ),
              child: words,
            ),
    );
  }
}

/// The name of the chord playing now stays right of the line, until the end of its block takes it
/// along.
class _BesideLine extends SingleChildLayoutDelegate {
  _BesideLine({required this.passedX, required ValueListenable<Duration> position})
    : super(relayout: passedX == null ? null : position);

  final ValueGetter<double>? passedX;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    (passedX?.call() ?? 0).clamp(0, max(0, size.width - childSize.width)).toDouble(),
    (size.height - childSize.height) / 2,
  );

  @override
  bool shouldRelayout(_BesideLine oldDelegate) => true;
}
