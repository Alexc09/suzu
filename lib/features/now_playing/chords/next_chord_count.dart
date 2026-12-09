import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/format/duration_format.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/chords/chord_timeline.dart';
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
  });

  final ChordTimeline timeline;
  final SongFollower song;
  final int index;
  final double gap;
  final TextStyle? style;

  static const int _mostDots = 8;
  static const double _dotSize = 7;
  static const double _dotGap = 4;

  /// A beat that has just begun still counts whole.
  static const double _beatTolerance = 0.01;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ChordColors.of(context);
    final textStyle = (style ?? AppChordsText.count).copyWith(color: colors.pale);
    final item = timeline.items[index];
    if (timeline.nextOf(index) == null) {
      return Text(
        item.isNoChord ? l10n.chordsNoMore : l10n.chordsLast,
        style: textStyle,
        textAlign: TextAlign.center,
      );
    }
    return _Changing(
      song: song,
      valueOf: (position) => _leftAt(item, position),
      builder: (context, left) {
        final isNear = left.beats <= _mostDots;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Opacity(
              opacity: isNear ? 1 : 0,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: _dotGap,
                children: [
                  for (var dot = 0; dot < min(_mostDots, max(1, item.beats.ceil())); dot++)
                    _Dot(isLeft: dot < left.beats, color: colors.accent),
                ],
              ),
            ),
            SizedBox(height: gap),
            Text(
              isNear
                  ? l10n.chordsInBeats(left.beats)
                  : l10n.chordsInTime(formatSongDuration(Duration(seconds: left.seconds))),
              style: textStyle,
              textAlign: TextAlign.center,
            ),
          ],
        );
      },
    );
  }

  /// Seconds stay 0 while beats are shown, so that nothing is built for them.
  ({int beats, int seconds}) _leftAt(TimelineChord item, Duration position) {
    final beats = max(1, (item.endBeat - timeline.beatAt(position) - _beatTolerance).ceil());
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

/// Builds only when the value changes, not on every frame.
class _Changing<T> extends StatefulWidget {
  const _Changing({required this.song, required this.valueOf, required this.builder});

  final SongFollower song;
  final T Function(Duration position) valueOf;
  final Widget Function(BuildContext context, T value) builder;

  @override
  State<_Changing<T>> createState() => _ChangingState<T>();
}

class _ChangingState<T> extends State<_Changing<T>> {
  late T _value;

  T _read() => widget.valueOf(widget.song.position.value);

  @override
  void initState() {
    super.initState();
    _value = _read();
    widget.song.position.addListener(_onPosition);
  }

  @override
  void didUpdateWidget(_Changing<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.song != widget.song) {
      oldWidget.song.position.removeListener(_onPosition);
      widget.song.position.addListener(_onPosition);
    }
    _value = _read();
  }

  @override
  void dispose() {
    widget.song.position.removeListener(_onPosition);
    super.dispose();
  }

  void _onPosition() {
    final value = _read();
    if (value != _value) setState(() => _value = value);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _value);
}
