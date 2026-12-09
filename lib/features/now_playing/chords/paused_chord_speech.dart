import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import 'shown_chords.dart';
import 'song_follower.dart';
import 'spoken_chord.dart';

/// Lets the screen reader say the chord now and the next one when they change, only while the song is
/// paused: it would talk over the music.
class PausedChordSpeech extends StatelessWidget {
  const PausedChordSpeech({
    super.key,
    required this.chords,
    required this.song,
    required this.child,
  });

  final ShownChords chords;
  final SongFollower song;
  final Widget child;

  /// A node without a size is not in the screen reader's tree.
  static const double _size = 1;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      child,
      Positioned(
        left: 0,
        top: 0,
        width: _size,
        height: _size,
        child: ListenableBuilder(
          listenable: Listenable.merge([song.isPlaying, song.chordIndex]),
          builder: (context, _) => song.isPlaying.value
              ? const SizedBox.shrink()
              : Semantics(
                  container: true,
                  liveRegion: true,
                  label: _words(AppLocalizations.of(context)),
                ),
        ),
      ),
    ],
  );

  String _words(AppLocalizations l10n) {
    final index = song.chordIndex.value;
    final next = chords.timeline.nextOf(index);
    final now = spokenChord(l10n, chords.nameOf(chords.timeline.items[index]));
    return next == null
        ? now
        : l10n.chordsSpokenNowAndNext(now, spokenChord(l10n, chords.nameOf(next)));
  }
}
