import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/trim_song/trim_song_page.dart';
import 'package:music_player/features/trim_song/trim_song_seams.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/fake_trim_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/trim_service.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';

void main() {
  late AppDatabase db;
  late FakeTrimService files;
  late List<String> seamCalls;
  late int songId;

  setUpAll(loadAppFonts);
  setUp(() async {
    db = inMemoryDatabase();
    songId = (await seedSongs(db, [scannedSong(1, durationMs: 200000)])).single;
    files = FakeTrimService(
      files: {1: const TrimFileInfo(fileType: 'mp3', isSupported: true, durationMs: 200000)},
    );
    seamCalls = [];
  });
  tearDown(() => db.close());

  Future<void> openPage(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
    Size size = phoneSize,
  }) async {
    usePhoneWindow(tester, size: size);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          trimServiceProvider.overrideWithValue(files),
          playerServiceProvider.overrideWithValue(FakePlayerService()),
          trimSongSeamsProvider.overrideWithValue(
            TrimSongSeams(
              releaseSong: (id) async => seamCalls.add('release $id'),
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
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  Finder saveButton() => find.widgetWithText(PillButton, 'Save');

  bool isSaveEnabled(WidgetTester tester) =>
      tester.widget<PillButton>(saveButton()).onPressed != null;

  Finder nudge(String edge, String step) => find.bySemanticsLabel('$edge: $step');

  for (final variant in themeVariants) {
    testWidgets('${variant.name}: the song, the whole song kept, Save off until a handle moves', (
      tester,
    ) async {
      await openPage(tester, brightness: variant.brightness, textScale: variant.textScale);
      expect(find.text('Trim song'), findsOneWidget);
      expect(find.text('Song 1'), findsOneWidget);
      expect(find.text('Artist A'), findsOneWidget);
      expect(find.text('0:00.0'), findsOneWidget);
      expect(find.text('3:20.0'), findsNWidgets(2)); // End and New length
      expect(isSaveEnabled(tester), isFalse);
      await tester.drag(find.byKey(const ValueKey('trim-start-handle')), const Offset(60, 0));
      await tester.pumpAndSettle();
      expect(find.text('0:00.0'), findsNothing);
      expect(isSaveEnabled(tester), isTrue);
      await expectAccessibleTapTargets(tester);
    });
  }

  testWidgets('landscape fits', (tester) async {
    await openPage(tester, size: Size(phoneSize.height, phoneSize.width));
    expect(find.byKey(const ValueKey('trim-end-handle')), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Play from start'), 200);
    expect(find.text('Play from start'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fine adjust by 0.1 s and 1 s, never less than 1 s kept', (tester) async {
    await openPage(tester);
    await tester.tap(nudge('Start', '+1 s'));
    await tester.tap(nudge('Start', '+0.1 s'));
    await tester.tap(nudge('End', '−1 s'));
    await tester.pump();
    expect(find.text('0:01.1'), findsOneWidget);
    expect(find.text('3:19.0'), findsOneWidget);
    expect(find.text('3:17.9'), findsOneWidget); // New length
    // Drag the end handle far past the start: it stops 1 s after it.
    await tester.drag(find.byKey(const ValueKey('trim-end-handle')), const Offset(-2000, 0));
    await tester.pump();
    expect(find.text('0:02.1'), findsOneWidget); // End
    expect(find.text('0:01.0'), findsOneWidget); // New length
  });

  testWidgets('Save asks first; Cancel changes nothing; Cut and save cuts, closes and says so', (
    tester,
  ) async {
    await openPage(tester);
    await tester.tap(nudge('Start', '+1 s'));
    await tester.tap(nudge('End', '−1 s'));
    await tester.pump();
    await tester.tap(saveButton());
    await tester.pumpAndSettle();
    expect(find.text('Cut “Song 1” to 3:18?'), findsOneWidget);
    expect(find.text('The cut parts are removed from the file for good.'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(files.trims, isEmpty);

    await tester.tap(saveButton());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cut and save'));
    await tester.pumpAndSettle();
    expect(files.trims, [(mediaStoreId: 1, startMs: 1000, endMs: 199000)]);
    expect(seamCalls, ['release $songId', 'after $songId 198000']);
    expect(find.byType(TrimSongPage), findsNothing);
    expect(find.text('Trimmed “Song 1” · 3:20 → 3:18'), findsOneWidget);
  });

  testWidgets('a dragged handle lands on a 0.1 s step, so the cut matches the times shown', (
    tester,
  ) async {
    await openPage(tester);
    await tester.drag(find.byKey(const ValueKey('trim-end-handle')), const Offset(-37, 0));
    await tester.pumpAndSettle();
    await tester.tap(saveButton());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cut and save'));
    await tester.pumpAndSettle();
    final endMs = files.trims.single.endMs;
    expect(endMs, lessThan(200000));
    expect(endMs % 100, 0);
  });

  testWidgets('a failed cut keeps the page and says the file was not changed', (tester) async {
    files.nextProblem = TrimProblem.verifyFailed;
    await openPage(tester);
    await tester.tap(nudge('Start', '+1 s'));
    await tester.pump();
    await tester.tap(saveButton());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cut and save'));
    await tester.pumpAndSettle();
    expect(find.byType(TrimSongPage), findsOneWidget);
    expect(find.text('Couldn’t trim “Song 1”. The file wasn’t changed.'), findsOneWidget);
    expect(seamCalls, ['release $songId']);
  });

  testWidgets('saying no to Android’s prompt changes nothing and shows no message', (tester) async {
    files.nextProblem = TrimProblem.accessDenied;
    await openPage(tester);
    await tester.tap(nudge('Start', '+1 s'));
    await tester.pump();
    await tester.tap(saveButton());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cut and save'));
    await tester.pumpAndSettle();
    expect(find.byType(TrimSongPage), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('previews play on their own player and turn back when they end', (tester) async {
    await openPage(tester);
    await tester.tap(nudge('End', '−1 s'));
    await tester.pump();
    await tester.tap(find.text('Play the last 5 s'));
    await tester.pump();
    expect(files.previews, [(mediaStoreId: 1, fromMs: 194000, toMs: 199000)]);
    expect(find.text('Stop'), findsOneWidget);
    files.endPreview();
    await tester.pump();
    expect(find.text('Stop'), findsNothing);
    await tester.tap(find.text('Play from start'));
    await tester.pump();
    await tester.tap(find.text('Stop'));
    await tester.pump();
    expect(files.previews.last, (mediaStoreId: 1, fromMs: 0, toMs: 199000));
    expect(files.stopCount, 1);
  });

  testWidgets('a file type the app can not cut says so, with Save off', (tester) async {
    files.files[1] = const TrimFileInfo(fileType: 'flac', isSupported: false, durationMs: 200000);
    await openPage(tester);
    expect(find.text('Trimming isn’t available for FLAC files yet.'), findsOneWidget);
    expect(find.byKey(const ValueKey('trim-start-handle')), findsNothing);
    expect(isSaveEnabled(tester), isFalse);
  });
}
