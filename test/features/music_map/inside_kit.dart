import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/features/music_map/bubbles/bubble_tuning.dart';
import 'package:music_player/features/music_map/inside/inside_motion.dart';
import 'package:music_player/features/music_map/inside/inside_song.dart';
import 'package:music_player/features/music_map/inside/inside_view.dart';
import 'package:music_player/features/music_map/inside/round_button.dart';

import '../../core/ui_test_kit.dart';

const testColors = InsideColors(
  ground: Color(0xFFCFE3C4),
  groundEdge: Color(0x665E8F4C),
  tree: Color(0xFF7DAA6A),
  shade: Color(0x1F000000),
  ring: Color(0xFF5E8F4C),
  lit: Color(0xFFFFC861),
  onLit: Color(0xFF4A3000),
  glow: Color(0xFFFFB038),
);

const _titles = [
  'Paper Lanterns',
  'Night Bus',
  'Glass Harbour',
  'Slow Orchard',
  'Tin Kites',
  'Umber',
];

/// Made-up songs, the most played first; eight at a time have the same plays.
List<InsideSong> madeUpSongs(int count, {int? onceMore}) => [
  for (var i = 0; i < count; i++)
    InsideSong(
      id: 100 + i * 7,
      title: '${_titles[i % _titles.length]} $i',
      artist: 'The Examples',
      plays: 1000 - i ~/ 8 * 10 + (100 + i * 7 == onceMore ? 1 : 0),
      cover: CoverArt(seedKey: '${100 + i * 7}', title: _titles[i % _titles.length]),
    ),
];

/// What the view was asked to do.
class Taps {
  final List<int> songs = [];
  int more = 0;
}

Widget insideApp({
  required List<InsideSong> songs,
  required Taps taps,
  int? current,
  bool isPlaying = true,
  bool disableAnimations = false,
  Size? size,
  InsideColors colors = testColors,
  Brightness brightness = Brightness.light,
  double textScale = 1,
  Widget? sign,
  BubbleTuning bubbles = const BubbleTuning(),
  Widget Function(Widget view)? around,
}) {
  final view = InsideView(
    songs: songs,
    currentSongId: current,
    isPlaying: isPlaying,
    seed: 5,
    colors: colors,
    sign: sign,
    bubbles: bubbles,
    onSongTap: (song) => taps.songs.add(song.id),
    onMoreTap: () => taps.more++,
  );
  return themedApp(
    around != null
        ? around(view)
        : size == null
        ? view
        : Center(
            child: SizedBox.fromSize(size: size, child: view),
          ),
    disableAnimations: disableAnimations,
    brightness: brightness,
    textScale: textScale,
  );
}

/// After this all covers have come in.
const allIn = Duration(seconds: 2);

/// The covers on show: song id (or "more") → where it is drawn.
Map<Object, Rect> shownCovers(WidgetTester tester) => {
  for (final element in find.byType(RoundButton).evaluate())
    (element.widget.key! as ValueKey).value as Object: tester.getRect(
      find.byElementPredicate((e) => e == element),
    ),
};

/// Frames with real steps: the covers never stop floating, so pumpAndSettle would not return.
Future<void> pumpFrames(WidgetTester tester, Duration time) async {
  const frame = Duration(milliseconds: 16);
  for (var passed = Duration.zero; passed < time; passed += frame) {
    await tester.pump(frame);
  }
}

/// How often the covers move in a second on a display of 125 Hz. [motion] is needed while the view
/// is covered and can't be found.
Future<int> stepsInASecond(WidgetTester tester, [InsideMotion? motion]) async {
  final watched = motion ?? tester.widget<RingedCover>(find.byType(RingedCover).first).motion;
  var steps = 0;
  void count() => steps++;
  watched.addListener(count);
  for (var frame = 0; frame < 125; frame++) {
    await tester.pump(const Duration(milliseconds: 8));
  }
  watched.removeListener(count);
  return steps;
}
