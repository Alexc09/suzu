import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/desk/desk_actions.dart';
import 'package:music_player/features/desk/desk_scene.dart';
import 'package:music_player/features/desk/desk_stage.dart';

import '../../core/ui_test_kit.dart';

/// Shared kit for the scenes of "Suzu on your desk": made-up songs, a window and paint counts.

const longJapaneseTitle = '雨上がりの駅前で君を待ちながら聴いた古いラジオの歌と、まだ言えないままの長い長い手紙';

const songLength = Duration(minutes: 5, seconds: 8);

/// What a test may change of a scene while it is on screen.
class DeskTestSong {
  final progress = ValueNotifier(const DeskProgress(Duration(minutes: 1, seconds: 59), songLength));
  final clock = ValueNotifier(DateTime(2026, 12, 28, 12, 25));

  DeskSceneData data({
    String title = 'Paper Boats on the Quiet River',
    String artist = 'The Lantern Club',
    Uint8List? coverBytes,
    bool isPlaying = true,
    bool? isMoving,
    bool isNight = false,
    bool isUpright = true,
    Stream<List<double>>? levels,
    DeskActions actions = DeskActions.none,
  }) => DeskSceneData(
    title: title,
    artist: artist,
    coverBytes: coverBytes,
    hue: 285,
    progress: progress,
    clock: clock,
    isPlaying: isPlaying,
    isNight: isNight,
    isMoving: isMoving ?? isPlaying,
    isUpright: isUpright,
    levels: levels,
    actions: actions,
  );
}

/// Writes down what the parts of a scene ask for, such as `jump 0.50`.
class DeskActionLog {
  final List<String> calls = [];

  late final actions = DeskActions(
    playPause: () => calls.add('playPause'),
    next: () => calls.add('next'),
    previous: () => calls.add('previous'),
    close: () => calls.add('close'),
    openScenes: () => calls.add('openScenes'),
    jumpTo: (share) => calls.add('jump ${share.toStringAsFixed(2)}'),
    beginDrag: (share) => calls.add('begin ${share.toStringAsFixed(2)}'),
    moveDrag: (share) => calls.add('move ${share.toStringAsFixed(2)}'),
    endDrag: () => calls.add('end'),
    cancelDrag: () => calls.add('cancel'),
  );
}

/// The stage as large as the window.
Widget deskApp(
  DeskScene scene,
  DeskSceneData data, {
  double textScale = 1,
  bool disableAnimations = false,
  bool is24Hour = true,
  bool isSmallPicture = false,
}) => themedApp(
  Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: is24Hour),
      child: DeskStage(scene: scene, data: data, isSmallPicture: isSmallPicture),
    ),
  ),
  textScale: textScale,
  disableAnimations: disableAnimations,
);

/// The only painter of the kind [T] on screen.
T painterOf<T extends CustomPainter>(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((paint) => paint.painter)
    .whereType<T>()
    .single;

/// A made-up cover with an up side, so that turning shows.
Future<Uint8List> paintTestCover() async {
  const side = 600.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawPaint(Paint()..color = const Color(0xFF4A5A8C));
  canvas.drawRect(const Rect.fromLTWH(0, 380, side, 220), Paint()..color = const Color(0xFFD9A55B));
  canvas.drawCircle(const Offset(420, 180), 90, Paint()..color = const Color(0xFFF3EBDD));
  final image = await recorder.endRecording().toImage(side.toInt(), side.toInt());
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return png!.buffer.asUint8List();
}

/// How often things of the kind [T] are painted while [duration] passes at 60 frames a second.
Future<int> countPaints<T extends RenderObject>(WidgetTester tester, Duration duration) async {
  var paints = 0;
  debugOnProfilePaint = (object) {
    if (object is T) paints++;
  };
  try {
    await pumpFrames(tester, duration);
  } finally {
    debugOnProfilePaint = null;
  }
  return paints;
}

/// Lets [duration] pass at 60 frames a second, as on a phone.
Future<void> pumpFrames(WidgetTester tester, Duration duration) async {
  const frame = Duration(microseconds: Duration.microsecondsPerSecond ~/ 60);
  for (var passed = Duration.zero; passed < duration; passed += frame) {
    await tester.pump(frame);
  }
}
