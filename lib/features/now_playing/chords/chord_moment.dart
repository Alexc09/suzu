import 'package:flutter/material.dart';

import '../../../core/format/duration_format.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/pressable.dart';
import '../../../data/chords/chord_timeline.dart';
import 'chord_colors.dart';
import 'chord_name_text.dart';
import 'chord_shape_view.dart';
import 'next_chord_count.dart';
import 'shown_chords.dart';
import 'song_follower.dart';
import 'spoken_chord.dart';

/// No motion if either chord is shorter than this.
const double _calmBeats = 2;

/// Whether a change between these two may move. Quick changes just swap.
bool isCalmChange(TimelineChord from, TimelineChord to) =>
    from.beats >= _calmBeats && to.beats >= _calmBeats;

/// The chord playing now and the one after it.
class ChordMoment {
  const ChordMoment({required this.chords, required this.song, required this.index});

  final ShownChords chords;
  final SongFollower song;
  final int index;

  TimelineChord get item => chords.timeline.items[index];
  TimelineChord? get next => chords.timeline.nextOf(index);
}

/// The chord's name, or its numeral in the name's place, or "No chord".
class ItemName extends StatelessWidget {
  const ItemName({
    super.key,
    required this.chords,
    required this.item,
    required this.size,
    this.height,
    required this.noChordStyle,
    required this.color,
    this.noChordColor,
    this.alignment = Alignment.center,
    this.fillsWidth = true,
    this.canShorten = false,
  });

  final ShownChords chords;
  final TimelineChord item;
  final double size;

  /// Null: as high as the name.
  final double? height;
  final TextStyle noChordStyle;
  final Color color;

  /// Null: paler than a name.
  final Color? noChordColor;
  final Alignment alignment;
  final bool fillsWidth;

  /// A small place: a name that would be too small to read leaves something out.
  final bool canShorten;

  @override
  Widget build(BuildContext context) {
    final labels = chords.labelsOf(item);
    final name = labels.firstOrNull;
    return SizedBox(
      height: height,
      width: fillsWidth ? double.infinity : null,
      child: Align(
        alignment: alignment,
        widthFactor: fillsWidth ? null : 1,
        heightFactor: height == null ? 1 : null,
        child: name == null
            ? FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  AppLocalizations.of(context).chordsNoChord,
                  style: noChordStyle.copyWith(color: noChordColor ?? ChordColors.of(context).pale),
                ),
              )
            : ChordNameText(
                name,
                size: size,
                color: color,
                alignment: alignment,
                shorterNames: canShorten ? labels.skip(1).toList() : const [],
                spoken: spokenLabel(AppLocalizations.of(context), chords, item),
              ),
      ),
    );
  }
}

/// What the hand holds for [item]; nothing for "no chord".
class HeldShape extends StatelessWidget {
  const HeldShape({
    super.key,
    required this.chords,
    required this.item,
    required this.size,
    this.isPale = false,
    this.drawnScale = 1,
  });

  final ShownChords chords;
  final TimelineChord item;
  final ChordShapeSize size;
  final bool isPale;

  /// See [ChordShapeView.drawnScale].
  final double drawnScale;

  @override
  Widget build(BuildContext context) {
    final held = chords.heldOf(item);
    if (held == null) return const SizedBox.expand();
    return ChordShapeView(
      chord: held,
      chordKey: chords.key,
      instrument: chords.instrument,
      isLeftHanded: chords.isLeftHanded,
      size: size,
      isPale: isPale,
      drawnScale: drawnScale,
    );
  }
}

/// The small line at a shape. With a capo "sounds like D", otherwise "Bass note: E" when the shape
/// leaves the bass note out.
class ShapeLine extends StatelessWidget {
  const ShapeLine({
    super.key,
    required this.chords,
    required this.item,
    this.style,
    this.color,
    this.textAlign = TextAlign.center,
  });

  final ShownChords chords;
  final TimelineChord item;
  final TextStyle? style;
  final Color? color;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    if (!chords.hasLineAt(item)) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final (text, spoken) = switch ((chords.heardNameOf(item), chords.bassNoteOf(item))) {
      (final heard?, _) => (
        l10n.chordsSoundsLike(heard.root + heard.rest),
        l10n.chordsSoundsLike(spokenChord(l10n, heard)),
      ),
      (_, final bass?) => (l10n.chordsBassNote(bass), l10n.chordsBassNote(spokenNote(l10n, bass))),
      // Only keeps the place.
      _ => ('', null),
    };
    final color = this.color ?? ChordColors.of(context).pale;
    final style = this.style ?? AppChordsText.soundsLike;
    final size = MediaQuery.textScalerOf(context).scale(style.fontSize!);
    return Semantics(
      label: spoken,
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          children: chordTextSpans(text, size: size, color: color),
        ),
        style: style.copyWith(color: color, fontSize: size),
        textScaler: TextScaler.noScaling,
        textAlign: textAlign,
      ),
    );
  }
}

/// A new chord comes in from the right. Quick changes just swap.
class ArrivingChord extends StatefulWidget {
  const ArrivingChord({super.key, required this.moment, required this.child});

  final ChordMoment moment;
  final Widget child;

  @override
  State<ArrivingChord> createState() => _ArrivingChordState();
}

class _ArrivingChordState extends State<ArrivingChord> with SingleTickerProviderStateMixin {
  static const double _fromRight = 14;
  static const double _fromOpacity = 0.3;

  late final AnimationController _arrival = AnimationController(
    vsync: this,
    duration: AppMotion.chordChange,
    value: 1,
  );

  @override
  void didUpdateWidget(ArrivingChord oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.moment.index == widget.moment.index) return;
    if (isCalmChange(oldWidget.moment.item, widget.moment.item) && !AppMotion.isReduced(context)) {
      _arrival.forward(from: 0);
    } else {
      _arrival.value = 1;
    }
  }

  @override
  void dispose() {
    _arrival.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _arrival,
    builder: (context, child) {
      final share = Curves.easeOut.transform(_arrival.value);
      return Transform.translate(
        offset: Offset(_fromRight * (1 - share), 0),
        child: Opacity(opacity: _fromOpacity + (1 - _fromOpacity) * share, child: child),
      );
    },
    child: widget.child,
  );
}

/// The tile of the next chord; a tap jumps there. At the end of the song only words.
class NextChordFrame extends StatelessWidget {
  const NextChordFrame({
    super.key,
    required this.moment,
    required this.padding,
    required this.child,
  });

  final ChordMoment moment;
  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final next = moment.next;
    if (next == null) {
      return Center(
        child: NextChordCount(
          timeline: moment.chords.timeline,
          song: moment.song,
          index: moment.index,
        ),
      );
    }
    final l10n = AppLocalizations.of(context);
    final spoken = spokenItem(l10n, moment.chords, next);
    return Semantics(
      button: true,
      label:
          '${l10n.chordsNext}: '
          '${l10n.chordsJumpTo(spoken, formatSongDuration(next.chord.start))}',
      onTap: () => moment.song.jumpTo(next),
      excludeSemantics: true,
      child: Pressable(
        onTap: () => moment.song.jumpTo(next),
        borderRadius: AppRadii.cardRadius,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: ChordColors.of(context).tile,
            borderRadius: AppRadii.cardRadius,
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
