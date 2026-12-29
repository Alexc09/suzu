import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/library_progressions.dart';
import 'package:music_player/data/chords/progression_finder.dart';
import 'package:music_player/data/chords/song_chords_codec.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/platform/models.dart';

import 'library_progressions_kit.dart';
import 'progression_test_kit.dart';

/// How a made-up song's beats run, and how the beat tracker hears them.
enum _Beats {
  /// One tempo, with 12 beats heard 18 ms late and the next 12 early.
  steady,

  /// The tempo drifts, each beat heard up to 50 ms off.
  drifting,

  /// The tempo drifts, and now and then 8 beats are heard as 10.
  slipping,
}

const int _roundCount = 16;
const int _slipEvery = 24;
const int _slipBeats = 8;
const int _heardInSlip = 10;

/// The axis loop (C G Am F, 4 beats each), with the last beat of each chord a wrong chord of about one
/// beat. Shorter than a beat it does not count and the loop has its name; otherwise there is none. So
/// the name depends on every step that works out the beats.
String _songOf(int seed, _Beats kind) {
  final random = Random(seed);
  double off(double most) => (random.nextDouble() * 2 - 1) * most;
  final beatCount = _roundCount * 16;
  final real = [0.0];
  for (var beat = 0; beat < beatCount; beat++) {
    real.add(
      real.last +
          switch (kind) {
            _Beats.steady => 500,
            _Beats.drifting => 500 + 90 * sin(beat / 20),
            _Beats.slipping => 500 + 25 * sin(beat / 40),
          },
    );
  }
  final heard = <double>[];
  for (var beat = 0; beat < beatCount; beat++) {
    final inSlip = beat % _slipEvery - (_slipEvery - _slipBeats);
    if (kind != _Beats.slipping) {
      heard.add(
        real[beat] + (kind == _Beats.drifting ? off(50) : ((beat ~/ 12).isEven ? 18 : -18)),
      );
    } else if (inSlip < 0) {
      heard.add(real[beat]);
    } else if (inSlip == 0) {
      final length = real[min(beat + _slipBeats, beatCount)] - real[beat];
      heard.addAll([for (var i = 0; i < _heardInSlip; i++) real[beat] + length * i / _heardInSlip]);
    }
  }
  SongChord chord(double from, double to, int root, String quality) => SongChord(
    start: Duration(milliseconds: from.round()),
    end: Duration(milliseconds: to.round()),
    rootPitchClass: root,
    quality: quality,
    bassPitchClass: null,
  );
  const loop = [(0, ''), (7, ''), (9, 'm'), (5, '')];
  final share = 0.93 + 0.08 * random.nextDouble();
  final chords = [
    for (var index = 0; index < beatCount ~/ 4; index++) ...[
      chord(
        real[index * 4],
        real[index * 4 + 4] - share * (real[index * 4 + 4] - real[index * 4 + 3]),
        loop[index % 4].$1,
        loop[index % 4].$2,
      ),
      chord(
        real[index * 4 + 4] - share * (real[index * 4 + 4] - real[index * 4 + 3]),
        real[index * 4 + 4],
        (loop[index % 4].$1 + 1 + index % 3) % 12,
        'm',
      ),
    ],
  ];
  return songChordsToJsonText(
    SongChords(
      model: ChordModel.fast,
      keyPitchClass: 0,
      isMinorKey: false,
      beats: [for (final beat in heard) Duration(milliseconds: max(0, beat.round()))],
      chords: chords,
    ),
  );
}

Set<String>? _namesOf(String chordsJson) => progressionNamesOf(
  (songId: 1, model: ChordModel.fast, songDurationMs: 0, chordsJson: chordsJson),
  known: realKnownProgressions,
  tuning: const ChordProgressionTuning(),
);

/// The names depend on all the files listed at [progressionFinderVersion]. When this fails after a change
/// in one of them, songs of the user have other names too: raise that version, then correct the names
/// here.
void main() {
  test('beats: the same names as when progressionFinderVersion was last raised', () {
    const axis = {'axis'};
    const none = <String>{};
    for (final (kind, seed, names) in const [
      (_Beats.steady, 0, axis),
      (_Beats.steady, 9, axis),
      (_Beats.steady, 14, axis),
      (_Beats.steady, 10, none),
      (_Beats.drifting, 0, axis),
      (_Beats.drifting, 7, axis),
      (_Beats.drifting, 10, axis),
      (_Beats.drifting, 8, axis),
      (_Beats.slipping, 0, axis),
      (_Beats.slipping, 20, axis),
      (_Beats.slipping, 10, none),
    ]) {
      expect(_namesOf(_songOf(seed, kind)), names, reason: '${kind.name}, song $seed');
    }
  });

  test('chords: the same names as when progressionFinderVersion was last raised', () {
    for (final (loop, names) in const [
      ('C G Am F', {'axis'}),
      ('Cadd9 G7 Am7 FM7', {'axis'}),
      ('C G A7 F', <String>{}),
      ('C G Am F C G Asus4 F', {'axis'}),
      ('C G Asus4 F', {'axis'}),
      ('C G Adim F', {'axis'}),
      ('F G Em Am', {'royalRoad'}),
      ('C Am Dm G', {'turnaround'}),
      ('C Dm Em F', <String>{}),
      ('Am G F E', {'andalusian'}),
      ('C B♭ F', {'mixolydian'}),
      ('C:8 F:4 C:4 G:2 F:2', <String>{}),
      ('C F Bdim Em Am Dm G', {'circleOfFifths'}),
      ('C:0.1 G Am F C:4', {'axis'}),
      // A loop of the song's own, with and without a progression as its heart.
      ('F C Dm G C', {'twoFiveOne'}),
      ('C G Am F Em', <String>{}),
      // A phrase that never goes round twice.
      ('Em C F Am C F Dm G C', {'twoFiveOne'}),
      // A verse and a chorus.
      (
        'C G Am F C G Am F C G Am F C G Am F F G Em Am F G Em Am F G Em Am F G Em Am',
        {'axis', 'royalRoad'},
      ),
    ]) {
      expect(_namesOf(chordsJsonOf(times(6, loop))), names, reason: loop);
    }
  });
}
