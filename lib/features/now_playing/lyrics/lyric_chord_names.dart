import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../chords/chord_colors.dart';
import '../chords/chord_name_text.dart';
import '../chords/shown_chords.dart';

/// What "With chords" adds to the lyrics.
class LyricsWithChords {
  const LyricsWithChords({required this.chords, required this.chordIndex});

  final ShownChords chords;

  /// The chord playing now.
  final ValueListenable<int> chordIndex;
}

/// Chord names above a word of the lyrics (`.lcs`, `.lc`); the one playing now is filled. Its text
/// does not scale by itself: inside a line the paragraph does it.
class LyricChordNames extends StatelessWidget {
  const LyricChordNames({super.key, required this.lyrics, required this.indexes});

  final LyricsWithChords lyrics;
  final List<int> indexes;

  static const double _gap = 4;
  static const double _side = 5;
  static const double _bottom = 1;
  static const BorderRadius _radius = BorderRadius.all(Radius.circular(6));

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: _bottom),
    child: Transform.translate(
      // The letters stand above the word's, the filled box reaches out.
      offset: const Offset(-_side, 0),
      child: Wrap(
        spacing: _gap,
        runSpacing: _gap,
        children: [
          for (final index in indexes)
            ValueListenableBuilder<int>(
              valueListenable: lyrics.chordIndex,
              builder: (context, now, _) => _name(context, index, isNow: index == now),
            ),
        ],
      ),
    ),
  );

  Widget _name(BuildContext context, int index, {required bool isNow}) {
    final scheme = context.colors;
    final color = isNow ? scheme.onPrimary : ChordColors.of(context).lyricName;
    final style = AppLyricsText.chordName.copyWith(color: color);
    final name = lyrics.chords.nameOf(lyrics.chords.timeline.items[index])!;
    return DecoratedBox(
      decoration: BoxDecoration(color: isNow ? scheme.primary : null, borderRadius: _radius),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _side),
        child: Text.rich(
          TextSpan(
            children: chordTextSpans(name.root + name.rest, size: style.fontSize!, color: color),
          ),
          style: style,
          maxLines: 1,
          softWrap: false,
          textScaler: TextScaler.noScaling,
        ),
      ),
    );
  }
}
