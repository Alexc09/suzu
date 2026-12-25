import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/page_bar.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/trim_song/trim_parts.dart';
import 'package:music_player/features/trim_song/trim_song_page.dart';
import 'package:music_player/features/trim_song/trim_song_seams.dart';
import 'package:music_player/features/trim_song/trim_strip.dart';
import 'package:music_player/features/trim_song/trim_view_model.dart';
import 'package:music_player/features/trim_song/trim_waveform_painters.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/fake_trim_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/trim_service.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';

void main() {
  late AppDatabase db;
  late FakeTrimService files;
  late FakePlayerService player;
  late List<String> seamCalls;
  late int songId;

  setUpAll(loadAppFonts);
  setUp(() async {
    db = inMemoryDatabase();
    songId = (await seedSongs(db, [scannedSong(1, durationMs: 200000)])).single;
    files = FakeTrimService(
      files: {1: const TrimFileInfo(fileType: 'mp3', isSupported: true, durationMs: 200000)},
    );
    player = FakePlayerService();
    seamCalls = [];
  });
  tearDown(() => db.close());

  Future<void> openPage(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
    Size size = phoneSize,
    bool isReducedMotion = false,
    bool settles = true,
  }) async {
    usePhoneWindow(tester, size: size);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          trimServiceProvider.overrideWithValue(files),
          playerServiceProvider.overrideWithValue(player),
          trimSongSeamsProvider.overrideWithValue(
            TrimSongSeams(
              releaseSong: (id) async {
                seamCalls.add('release $id');
                return () async => seamCalls.add('back to $id');
              },
              afterTrim: (id, outcome) async => seamCalls.add('after $id ${outcome.durationMs}'),
            ),
          ),
        ],
        child: themedApp(
          Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute<void>(builder: (_) => TrimSongPage(songId: songId))),
                child: const Text('Open'),
              ),
            ),
          ),
          brightness: brightness,
          textScale: textScale,
          disableAnimations: isReducedMotion,
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    if (settles) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  Finder saveButton() => find.widgetWithText(TrimButton, 'Save');

  bool isSaveEnabled(WidgetTester tester) =>
      tester.widget<TrimButton>(saveButton()).onPressed != null;

  Finder nudge(String label) => find.bySemanticsLabel(label);

  TrimSongState stateOf(WidgetTester tester) => ProviderScope.containerOf(
    tester.element(find.byType(TrimSongPage)),
  ).read(trimSongViewModelProvider(songId));

  Rect waveOf(WidgetTester tester) => tester.getRect(
    find.byWidgetPredicate((w) => w is CustomPaint && w.painter is TrimWavePainter),
  );

  /// A place on the waveform, 0 at its left side and 1 at its right, off the handles' tabs.
  Offset onWave(WidgetTester tester, double fraction) {
    final wave = waveOf(tester);
    return Offset(wave.left + wave.width * fraction, wave.center.dy);
  }

  (int, int) keptOf(WidgetTester tester) {
    final selection = stateOf(tester).selection!;
    return (selection.startMs, selection.endMs);
  }

  Future<void> zoomIn(WidgetTester tester, {int times = 1}) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(find.byTooltip('Zoom in'));
      await tester.pumpAndSettle();
    }
  }

  Future<void> cutOneSecond(WidgetTester tester) async {
    await tester.ensureVisible(nudge('Move the start 1 second later'));
    await tester.tap(nudge('Move the start 1 second later'));
    await tester.pump();
    await tester.tap(saveButton());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cut and save'));
    await tester.pump();
  }

  for (final variant in themeVariants) {
    testWidgets('${variant.name}: the song, the whole song kept, Save off until a handle moves', (
      tester,
    ) async {
      await openPage(tester, brightness: variant.brightness, textScale: variant.textScale);
      expect(find.text('Trim song'), findsOneWidget);
      expect(find.text('Song 1'), findsOneWidget);
      expect(find.text('Artist A · 3:20 · MP3'), findsOneWidget);
      expect(find.text('0:00.0'), findsWidgets);
      expect(find.text('was 3:20'), findsOneWidget);
      expect(isSaveEnabled(tester), isFalse);
      await tester.dragFrom(
        tester.getCenter(find.byKey(const ValueKey('trim-start-handle'))),
        const Offset(60, 0),
      );
      await tester.pumpAndSettle();
      expect(keptOf(tester).$1, greaterThan(0));
      expect(isSaveEnabled(tester), isTrue);
      await expectAccessibleTapTargets(tester);
      expect(tester.takeException(), isNull);
    });
  }

  for (final width in [320.0, 360.0]) {
    testWidgets('$width wide at 200% text: nothing overflows', (tester) async {
      await openPage(tester, size: Size(width, 700), textScale: largeTextScale);
      await tester.ensureVisible(nudge('Move the end 1 second later'));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the design’s places on a 360 wide phone', (tester) async {
    await openPage(tester, size: const Size(360, 800));
    final top = tester.getBottomLeft(find.byType(PageBar)).dy;
    Rect at(Rect rect) => rect.translate(0, -top);
    expect(at(waveOf(tester)), const Rect.fromLTWH(24, 148, 312, 140));
    expect(at(tester.getRect(find.byType(TrimStrip))), const Rect.fromLTWH(62, 314, 236, 48));
    final play = at(tester.getRect(find.widgetWithText(TrimButton, 'Play')));
    expect((play.left, play.top, play.height), (16, 478, 48));
    final last = at(tester.getRect(find.widgetWithText(TrimButton, 'Play the last 3 s')));
    expect((last.right, last.top, last.left - play.right), (344, 478, 10));
  });

  testWidgets('landscape: the buttons are beside the waveform', (tester) async {
    await openPage(tester, size: const Size(915, 412));
    expect(waveOf(tester).height, 84);
    final play = tester.getRect(find.widgetWithText(TrimButton, 'Play'));
    expect(play.left, greaterThan(waveOf(tester).right));
    expect(tester.takeException(), isNull);
  });

  testWidgets('fine-tune by 0.1 s and 1 s, never less than 1 s kept', (tester) async {
    await openPage(tester);
    await tester.tap(nudge('Move the start 1 second later'));
    await tester.tap(nudge('Move the start 0.1 seconds later'));
    await tester.tap(nudge('Move the end 1 second earlier'));
    await tester.pump();
    expect(keptOf(tester), (1100, 199000));
    // Drag the end handle far past the start: it stops 1 s after it.
    await tester.dragFrom(
      tester.getCenter(find.byKey(const ValueKey('trim-end-handle'))),
      const Offset(-2000, 0),
    );
    await tester.pump();
    expect(keptOf(tester), (1100, 2100));
  });

  testWidgets('dragging the middle moves the kept part and keeps its length', (tester) async {
    await openPage(tester);
    await tester.dragFrom(onWave(tester, 0) - const Offset(8, 0), const Offset(91, 0));
    await tester.pump();
    await tester.dragFrom(onWave(tester, 1) + const Offset(8, 0), const Offset(-91, 0));
    await tester.pump();
    final (start, end) = keptOf(tester);
    await tester.dragFrom(onWave(tester, 0.5), const Offset(36.4, 0));
    await tester.pumpAndSettle();
    expect(keptOf(tester), (start + 20000, end + 20000));
    expect(stateOf(tester).isPreviewing, isFalse);
  });

  testWidgets('a pinch zooms round the moment between the fingers and cancels a drag', (
    tester,
  ) async {
    await openPage(tester);
    final first = await tester.startGesture(onWave(tester, 0) - const Offset(8, 0), pointer: 1);
    await first.moveBy(const Offset(40, 0));
    await tester.pump();
    expect(keptOf(tester).$1, greaterThan(0));
    final firstAt = onWave(tester, 0) + const Offset(32, 0);
    final second = await tester.startGesture(firstAt + const Offset(60, 0), pointer: 2);
    await tester.pump();
    expect(keptOf(tester), (0, 200000));
    final middle = (firstAt.dx + 30 - waveOf(tester).left) / waveOf(tester).width;
    final heldMs = stateOf(tester).viewport!.msAt(middle);
    await first.moveBy(const Offset(-30, 0));
    await second.moveBy(const Offset(30, 0));
    await tester.pump();
    final viewport = stateOf(tester).viewport!;
    expect(viewport.spanMs, closeTo(100000, 1));
    expect(viewport.msAt(middle), closeTo(heldMs, 1));
    // The finger that is left does nothing.
    await second.up();
    await first.moveBy(const Offset(50, 0));
    await first.up();
    await tester.pump();
    expect(stateOf(tester).viewport, viewport);
    expect(keptOf(tester), (0, 200000));
    expect(files.previews, isEmpty);
  });

  testWidgets('zoom buttons: 2× a step down to 5 s; the strip and one finger scroll', (
    tester,
  ) async {
    await openPage(tester);
    expect(stateOf(tester).viewport!.isZoomed, isFalse);
    await zoomIn(tester);
    expect(stateOf(tester).viewport!.spanMs, closeTo(100000, 1));
    await zoomIn(tester, times: 5);
    expect(stateOf(tester).viewport!.spanMs, 5000);
    expect(stateOf(tester).viewport!.canZoomIn, isFalse);
    expect(find.text('0:05.0'), findsOneWidget);

    final strip = tester.getRect(find.byType(TrimStrip));
    await tester.tapAt(strip.center);
    await tester.pump();
    expect(stateOf(tester).viewport!.fromMs, closeTo(97500, 1));
    await tester.dragFrom(onWave(tester, 0.5), const Offset(-72.8, 0));
    await tester.pumpAndSettle();
    expect(stateOf(tester).viewport!.fromMs, closeTo(98500, 1));
    expect(keptOf(tester), (0, 200000));

    // A fine-tune button brings its handle back into view.
    await tester.tap(nudge('Move the start 1 second later'));
    await tester.pump();
    expect(stateOf(tester).viewport!.contains(1000), isTrue);
    await tester.tap(find.byTooltip('Zoom out'));
    await tester.pumpAndSettle();
    expect(stateOf(tester).viewport!.spanMs, closeTo(10000, 1));
  });

  testWidgets('a handle held at the side of the zoomed waveform scrolls it on', (tester) async {
    await openPage(tester);
    await zoomIn(tester, times: 3);
    final wave = waveOf(tester);
    final finger = await tester.startGesture(onWave(tester, 0) - const Offset(8, 0));
    await finger.moveTo(Offset(wave.right, wave.center.dy));
    await tester.pump();
    final before = stateOf(tester).viewport!;
    for (var i = 0; i < 31; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    final after = stateOf(tester).viewport!;
    expect((after.fromMs - before.fromMs) / after.spanMs, closeTo(0.5, 0.03));
    expect(after.contains(keptOf(tester).$1), isTrue);
    await finger.up();
    await tester.pump();
    final resting = stateOf(tester).viewport;
    await tester.pump(const Duration(milliseconds: 200));
    expect(stateOf(tester).viewport, resting);
  });

  testWidgets('Save asks first; Cancel changes nothing; Cut and save cuts, closes and says so', (
    tester,
  ) async {
    await openPage(tester);
    await tester.tap(nudge('Move the start 1 second later'));
    await tester.tap(nudge('Move the end 1 second earlier'));
    await tester.pump();
    await tester.tap(saveButton());
    await tester.pumpAndSettle();
    expect(find.text('Cut “Song 1” to 3:18?'), findsOneWidget);
    expect(find.text('The cut parts are removed from the file for good.'), findsOneWidget);
    expect(find.text('0:01.0 to 3:19.0'), findsOneWidget);
    expect(find.text('3:20 → 3:18'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(files.trims, isEmpty);

    files
      ..trimGate = Completer()
      ..savedShortfallMs = 30;
    await tester.tap(saveButton());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cut and save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.fling(find.text('Cut “Song 1” to 3:18?'), const Offset(0, 500), 3000);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Trimming…'), findsOneWidget, reason: 'can not be dragged shut');
    files.trimGate!.complete();
    await tester.pumpAndSettle();
    expect(files.trims, [(mediaStoreId: 1, startMs: 1000, endMs: 199000, shownMs: 200000)]);
    expect(seamCalls, ['release $songId', 'after $songId 197970']);
    expect(find.byType(TrimSongPage), findsNothing);
    // 3:17.97, as the song lists show it.
    expect(find.text('Trimmed “Song 1” · 3:20 → 3:17'), findsOneWidget);
  });

  for (final decodedMs in [361300, 110000]) {
    testWidgets('a decoded length far from Android’s ($decodedMs) is the one to cut', (
      tester,
    ) async {
      files.decodedMs[1] = decodedMs;
      await openPage(tester);
      expect(keptOf(tester), (0, decodedMs));
      expect(stateOf(tester).viewport!.durationMs, decodedMs);
      await tester.tap(nudge('Move the end 1 second earlier'));
      await tester.pump();
      await tester.tap(saveButton());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cut and save'));
      await tester.pumpAndSettle();
      expect(files.trims.single.shownMs, decodedMs);
      expect(files.trims.single.endMs, closeTo(decodedMs - 1000, 100));
    });
  }

  testWidgets('a decoded length close to Android’s changes nothing', (tester) async {
    files.decodedMs[1] = 199800;
    await openPage(tester);
    expect(keptOf(tester), (0, 200000));
  });

  for (final (problem, icon, reason) in [
    (TrimProblem.verifyFailed, null, 'The file wasn’t changed.'),
    (
      TrimProblem.notEnoughSpace,
      AppIcons.discFull,
      'Not enough free space on the phone to trim this song safely.',
    ),
    (
      TrimProblem.restoreFailed,
      AppIcons.errorIcon,
      'Writing failed, and the old file couldn’t be put back. '
          'The old song is in Music/Rescued songs/one.mp3.',
    ),
  ]) {
    testWidgets('${problem.name}: a sheet says why, and the handles stay', (tester) async {
      files
        ..nextRescuedPath = 'Music/Rescued songs/one.mp3'
        ..nextProblem = problem;
      await openPage(tester);
      await cutOneSecond(tester);
      await tester.pumpAndSettle();
      expect(find.text('Couldn’t trim “Song 1”.'), findsOneWidget);
      expect(find.text(reason), findsOneWidget);
      for (final sign in [AppIcons.errorIcon, AppIcons.discFull]) {
        expect(find.byIcon(sign), sign == icon ? findsOneWidget : findsNothing);
      }
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(keptOf(tester), (1000, 200000));
      // Only a write moves the player off the song, and it stays off a song that is broken.
      expect(seamCalls, [if (problem == TrimProblem.restoreFailed) 'release $songId']);
    });
  }

  testWidgets('saying no to Android’s prompt changes nothing and shows no message', (tester) async {
    files.nextProblem = TrimProblem.accessDenied;
    await openPage(tester);
    await cutOneSecond(tester);
    await tester.pumpAndSettle();
    expect(find.byType(TrimSongPage), findsOneWidget);
    expect(find.text('Cut and save'), findsNothing);
    expect(find.text('Couldn’t trim “Song 1”.'), findsNothing);
  });

  testWidgets('previews pause the app’s player, read Stop and turn back when they end', (
    tester,
  ) async {
    await openPage(tester);
    await tester.tap(nudge('Move the end 1 second earlier'));
    await tester.pump();
    await tester.tap(find.text('Play the last 3 s'));
    await tester.pump();
    expect(files.previews, [(mediaStoreId: 1, fromMs: 196000, toMs: 199000)]);
    expect(find.text('Stop'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
    files.endPreview();
    await tester.pump();
    expect(find.text('Stop'), findsNothing);

    await tester.tapAt(onWave(tester, 0.25));
    await tester.pump();
    expect(files.previews.last.fromMs, closeTo(50000, 1));
    // "Play" stops a preview started by a tap too.
    expect(find.text('Play'), findsNothing);
    await tester.tap(find.text('Stop'));
    await tester.pump();
    expect(files.stopCount, 1);
    expect(stateOf(tester).isPreviewing, isFalse);
  });

  testWidgets('a tap on a cut part plays nothing', (tester) async {
    await openPage(tester);
    await tester.dragFrom(onWave(tester, 0) - const Offset(8, 0), const Offset(180, 0));
    await tester.pump();
    await tester.tapAt(onWave(tester, 0.1));
    await tester.pump();
    expect(files.previews, isEmpty);
  });

  testWidgets('the playhead runs from when the sound starts, and the page turns with it', (
    tester,
  ) async {
    await openPage(tester);
    await zoomIn(tester, times: 6);
    await tester.tap(find.text('Play'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(stateOf(tester).playheadMs, 0);
    files.beginPreviewSound(0);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(stateOf(tester).playheadMs, closeTo(2000, 20));
    expect(stateOf(tester).viewport!.fromMs, 0);
    await tester.pump(const Duration(milliseconds: 2800));
    expect(stateOf(tester).viewport!.fromMs, closeTo(4300, 30));
    // After the user scrolls, the view stays where they put it.
    await tester.dragFrom(onWave(tester, 0.5), const Offset(40, 0));
    await tester.pump();
    final placed = stateOf(tester).viewport;
    await tester.pump(const Duration(seconds: 20));
    expect(stateOf(tester).viewport, placed);
    files.endPreview();
    await tester.pumpAndSettle();
  });

  testWidgets('reduced motion: the playhead jumps once a second, and zoom is at once', (
    tester,
  ) async {
    await openPage(tester, isReducedMotion: true);
    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pump();
    expect(stateOf(tester).viewport!.spanMs, closeTo(100000, 1));
    await tester.tap(find.text('Play'));
    await tester.pump();
    files.beginPreviewSound(0);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1700));
    expect(stateOf(tester).playheadMs, 1000);
    files.endPreview();
    await tester.pumpAndSettle();
  });

  testWidgets('a screen reader can move handles and the kept part, scroll and play', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openPage(tester);
    final start = tester.semantics.find(find.bySemanticsLabel('Start of the part to keep'));
    expect(start.value, 'Start 0:00.0');
    tester.semantics.increase(find.semantics.byLabel('Start of the part to keep'));
    await tester.pump();
    expect(keptOf(tester).$1, 100);
    await zoomIn(tester, times: 2);
    tester.semantics.increase(find.semantics.byLabel('Part of the song in view'));
    await tester.pump();
    expect(stateOf(tester).viewport!.fromMs, closeTo(10000, 1));
    tester.semantics.tap(find.semantics.byLabel('Play from the middle of the part in view'));
    await tester.pump();
    expect(files.previews.last.fromMs, closeTo(35000, 1));
    files.endPreview();
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets('a swipe from the side belongs to the waveform only while the page is open', (
    tester,
  ) async {
    await openPage(tester);
    final wave = waveOf(tester);
    expect(files.handleArea!.top, lessThan(wave.top * 2));
    expect(files.handleArea!.left, 0);
    await tester.tap(find.byIcon(AppIcons.arrowBack));
    await tester.pumpAndSettle();
    expect(find.byType(TrimSongPage), findsNothing);
    expect(files.handleArea, isNull);
  });

  testWidgets('while the song is read: bars, the hint and Save off', (tester) async {
    files.waveformGate = Completer();
    await openPage(tester, settles: false);
    expect(find.text('Reading the song…'), findsOneWidget);
    expect(isSaveEnabled(tester), isFalse);
    files.waveformGate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Reading the song…'), findsNothing);
  });

  testWidgets('a song that can’t be read says so, and Try again reads it again', (tester) async {
    files.isWaveformBroken = true;
    await openPage(tester);
    expect(find.text('Couldn’t read this song’s sound.'), findsOneWidget);
    expect(find.text('The file may be damaged. The song still plays as before.'), findsOneWidget);
    files.isWaveformBroken = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Play'), findsOneWidget);
  });

  testWidgets('a file type the app can not cut says so, with Save off', (tester) async {
    files.files[1] = const TrimFileInfo(fileType: 'wma', isSupported: false, durationMs: 200000);
    await openPage(tester);
    expect(find.text('Trimming isn’t available for WMA files yet.'), findsOneWidget);
    expect(
      find.text('Most MP3, WAV, M4A, FLAC, OGG and Opus songs can be trimmed.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('trim-start-handle')), findsNothing);
    expect(isSaveEnabled(tester), isFalse);
  });

  testWidgets('one file of a type that can be cut else: only this file can’t', (tester) async {
    files.files[1] = const TrimFileInfo(fileType: 'ogg', isSupported: false, durationMs: 200000);
    await openPage(tester);
    expect(find.text('This OGG file can’t be trimmed.'), findsOneWidget);
    expect(find.textContaining('isn’t available'), findsNothing);
  });

  testWidgets('an MP4 that can not be cut: only this file can’t, as other MP4s can', (
    tester,
  ) async {
    files.files[1] = const TrimFileInfo(fileType: 'mp4', isSupported: false, durationMs: 200000);
    await openPage(tester);
    expect(find.text('This MP4 file can’t be trimmed.'), findsOneWidget);
    expect(find.textContaining('isn’t available'), findsNothing);
  });

  testWidgets('Android 10 says that trimming needs Android 11', (tester) async {
    files.files[1] = const TrimFileInfo(
      fileType: 'mp3',
      isSupported: true,
      durationMs: 200000,
      canChangeFiles: false,
      androidVersion: '10',
    );
    await openPage(tester);
    expect(find.text('Trimming songs needs Android 11 or newer.'), findsOneWidget);
    expect(
      find.text('This phone runs Android 10. The song still plays as before.'),
      findsOneWidget,
    );
  });
}
