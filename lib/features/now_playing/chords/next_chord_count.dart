import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/format/duration_format.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/whole_words.dart';
import '../../../data/chords/chord_timeline.dart';
import 'build_on_change.dart';
import 'chord_colors.dart';
import 'song_follower.dart';

/// How long until the chord after item [index]: dots and "in 4 beats", or "in 0:12" when it is far
/// away. At the end of the song "Last chord", then "No more chords".
class NextChordCount extends StatelessWidget {
  const NextChordCount({
    super.key,
    required this.timeline,
    required this.song,
    required this.index,
    this.gap = 6,
    this.style,
    this.color,
    this.hasDots = true,
    this.saysNext = false,
  });

  final ChordTimeline timeline;
  final SongFollower song;
  final int index;
  final double gap;
  final TextStyle? style;
  final Color? color;
  final bool hasDots;

  /// "Next in 4 beats", where it stands at the chord playing now.
  final bool saysNext;

  static const int _mostDots = 8;
  static const double _dotSize = 7;
  static const double _dotGap = 4;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ChordColors.of(context);
    final textStyle = (style ?? AppChordsText.count).copyWith(color: color ?? colors.pale);
    final item = timeline.items[index];
    if (timeline.nextOf(index) == null) {
      return Text(
        item.isNoChord ? l10n.chordsNoMore : l10n.chordsLast,
        style: textStyle,
        textAlign: TextAlign.center,
      );
    }
    return BuildOnChange(
      listenable: song.position,
      valueOf: () => _leftAt(item, song.position.value),
      builder: (context, left) {
        final isNear = left.beats <= _mostDots;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hasDots) ...[
              Opacity(
                opacity: isNear ? 1 : 0,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: _dotGap,
                    children: [
                      for (var dot = 0; dot < min(_mostDots, max(1, item.boxCount)); dot++)
                        _Dot(isLeft: dot < left.beats, color: colors.accent),
                    ],
                  ),
                ),
              ),
              SizedBox(height: gap),
            ],
            // Built once a beat at most (see [_leftAt]).
            WholeWords(
              child: Text(
                _words(l10n, left, isNear: isNear),
                style: textStyle,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        );
      },
    );
  }

  String _words(AppLocalizations l10n, ({int beats, int seconds}) left, {required bool isNear}) {
    if (isNear) {
      return saysNext ? l10n.chordsNextInBeats(left.beats) : l10n.chordsInBeats(left.beats);
    }
    final time = formatSongDuration(Duration(seconds: left.seconds));
    return saysNext ? l10n.chordsNextInTime(time) : l10n.chordsInTime(time);
  }

  /// Whole beats, so that the count changes on the beat: a chord that starts or ends between two beats
  /// counts from and to the beat nearest to it, as its boxes in the table. Seconds stay 0 while beats
  /// are shown, so that nothing is built for them.
  ({int beats, int seconds}) _leftAt(TimelineChord item, Duration position) {
    final beat = timeline.beatAt(position).floor();
    final from = position >= item.chord.start ? max(beat, item.firstBox) : beat;
    final beats = max(1, item.endBox - from);
    if (beats <= _mostDots) return (beats: beats, seconds: 0);
    final left = item.chord.end - position;
    return (
      beats: _mostDots + 1,
      seconds: (left.inMilliseconds / Duration.millisecondsPerSecond).ceil(),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.isLeft, required this.color});

  final bool isLeft;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: NextChordCount._dotSize,
    height: NextChordCount._dotSize,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: isLeft ? color : null,
      border: Border.all(color: color),
    ),
  );
}
