import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/app_gate.dart';
import 'package:music_player/features/now_playing/now_playing_mode.dart';

void main() {
  NowPlayingMode? modeOf(String? request, {int? playing = 7, bool isChordsOn = true}) =>
      nowPlayingModeOf(request, playingSongId: playing, isChordsOn: isChordsOn);

  test('a widget tap opens Now playing', () {
    expect(modeOf('now_playing'), NowPlayingMode.cover);
    expect(modeOf(null), isNull);
  });

  test('the chords notification opens the chords of the song playing, otherwise nothing', () {
    expect(modeOf('chords:7'), NowPlayingMode.chords);
    expect(modeOf('chords:8'), isNull, reason: 'another song plays: the app stays where it was');
    expect(modeOf('chords:7', playing: null), isNull);
    expect(modeOf('chords:7', isChordsOn: false), isNull);
    expect(modeOf('chords:x'), isNull);
  });
}
