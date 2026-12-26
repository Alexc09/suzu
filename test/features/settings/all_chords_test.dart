import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/settings_group.dart';
import 'package:music_player/data/library_chords/library_chords_controller.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/queries/library_chords_queries.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/settings/all_chords/all_chords_row.dart';
import 'package:music_player/platform/fake_library_chords_service.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/library_chords_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';

/// Android can't note the job: the storage is full.
class _FullPhoneService extends FakeLibraryChordsService {
  @override
  Future<void> start(
    List<LibraryChordsSong> songs, {
    required ChordModel model,
    required bool onlyWhileCharging,
  }) => Future.error(PlatformException(code: 'SQLiteFullException'));
}

void main() {
  const minute = Duration.millisecondsPerMinute;
  late FakeLibraryChordsService service;
  late List<SongWithChordModels> songs;

  setUpAll(loadAppFonts);
  setUp(() {
    service = FakeLibraryChordsService();
    songs = [
      for (var id = 1; id <= 600; id++) (mediaStoreId: id, durationMs: 4 * minute, models: {}),
      for (var id = 601; id <= 603; id++) (mediaStoreId: id, durationMs: 61 * minute, models: {}),
    ];
  });

  Future<void> pump(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    usePhoneWindow(tester);
    final db = inMemoryDatabase();
    addTearDown(() => tester.runAsync(db.close));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
          libraryServiceProvider.overrideWithValue(FakeLibraryService()),
          libraryChordsServiceProvider.overrideWithValue(service),
          libraryChordsProvider.overrideWith(() => _SongsFromTheTest(() => songs)),
          songsWithChordModelsProvider.overrideWith((ref) => Stream.value(songs)),
        ],
        child: themedApp(
          Scaffold(
            body: ListView(
              children: const [
                SettingsGroup(label: 'AI features', children: [AllChordsRow()]),
              ],
            ),
          ),
          brightness: brightness,
          textScale: textScale,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  const title = 'Analyse chords for all songs';

  for (final variant in themeVariants) {
    testWidgets('the sheet in ${variant.name}', (tester) async {
      await pump(tester, brightness: variant.brightness, textScale: variant.textScale);
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Analyse 600 songs'), findsOneWidget);
    });
  }

  testWidgets('the sheet says how many, how long and what is left out, then starts Fast', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    expect(find.text('600 songs don’t have Fast chords yet.'), findsOneWidget);
    expect(
      find.textContaining('About 13 seconds a song.\nAll 600 songs: about 2\u00A0h 10\u00A0min'),
      findsOneWidget,
    );
    expect(find.text('Uses battery and goes on in the background'), findsOneWidget);
    expect(find.text('3 songs over 1 hour are left out'), findsOneWidget);
    expect(find.text('To analyse one, play it and open Chords.'), findsOneWidget);
    expect(find.textContaining('Your songs show'), findsNothing);
    await tester.tap(find.text('Analyse 600 songs'));
    await tester.pumpAndSettle();
    expect((service.model, service.pending.length), (ChordModel.fast, 600));
    expect(find.text('0 of 600 songs · Fast · about 2\u00A0h 10\u00A0min left'), findsOneWidget);
  });

  testWidgets('on a full phone it says that nothing was changed', (tester) async {
    service = _FullPhoneService();
    await pump(tester);
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Analyse 600 songs'));
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t save. Nothing was changed.'), findsOneWidget);
  });

  testWidgets('Detailed says its own time and that songs show Fast chords now', (tester) async {
    await pump(tester);
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Detailed'));
    await tester.pumpAndSettle();
    expect(find.textContaining('All 600 songs: about 34\u00A0h'), findsOneWidget);
    expect(find.text('Your songs show Fast chords now'), findsOneWidget);
    await tester.tap(find.text('Analyse 600 songs'));
    await tester.pumpAndSettle();
    expect(service.model, ChordModel.detailed);
  });

  testWidgets('while it runs the row counts and Stop ends it', (tester) async {
    service.pending = [for (var id = 1; id <= 4; id++) (mediaStoreId: id, durationMs: minute)];
    service.finishNext(null);
    await pump(tester);
    expect(find.text('1 of 4 songs · Fast · about 2\u00A0h 10\u00A0min left'), findsOneWidget);
    service
      ..activity = LibraryChordsActivity.waitingForCharging
      ..send();
    await tester.pumpAndSettle();
    expect(find.text('1 of 4 songs · Fast\nPaused · waiting for charging'), findsOneWidget);
    service
      ..activity = LibraryChordsActivity.waitingForSongAnalysis
      ..send();
    await tester.pumpAndSettle();
    expect(find.text('1 of 4 songs · Fast\nGoes on after the song analysis'), findsOneWidget);
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(service.pending, isEmpty);
    expect(find.text('Stop'), findsNothing);
    expect(find.text('Stopped. No songs got chords.'), findsOneWidget);
  });

  testWidgets('after the last song the row says so, until a new song comes', (tester) async {
    songs = [
      (mediaStoreId: 1, durationMs: minute, models: {ChordModel.fast}),
      (mediaStoreId: 2, durationMs: minute, models: {}),
    ];
    service.pending = [for (var id = 1; id <= 2; id++) (mediaStoreId: id, durationMs: minute)];
    service
      ..finishNext(const SongChords(model: ChordModel.fast, chords: []))
      ..finishNext(null);
    await service.confirmResults([1]);
    await pump(tester);
    expect(find.text('Every song has chords.\n1 song could not be analysed.'), findsOneWidget);
    songs = [...songs, (mediaStoreId: 3, durationMs: minute, models: {})];
    await tester.pumpWidget(const SizedBox.shrink());
    await pump(tester);
    expect(find.text('1 song without chords'), findsOneWidget);
  });

  testWidgets('no song left: Start is off', (tester) async {
    songs = [
      (mediaStoreId: 1, durationMs: minute, models: {ChordModel.fast}),
    ];
    await pump(tester);
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    expect(find.text('There is no song left to analyse with Fast.'), findsOneWidget);
    await tester.tap(find.text('Analyse'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('Cancel'), findsOneWidget);
    await tester.tap(find.text('Detailed'));
    await tester.pumpAndSettle();
    expect(find.text('1 song doesn’t have Detailed chords yet.'), findsOneWidget);
  });

  testWidgets('with only long songs left the row says so, and the sheet what to do', (
    tester,
  ) async {
    songs = [
      (mediaStoreId: 1, durationMs: 60 * minute, models: {ChordModel.fast}),
      (mediaStoreId: 2, durationMs: 90 * minute, models: {ChordModel.fast}),
      (mediaStoreId: 3, durationMs: 60 * minute + 1000, models: {}),
    ];
    await pump(tester);
    expect(find.text('Every song has chords, except 1 song over 1 hour.'), findsOneWidget);
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    expect(find.text('1 song over 1 hour is left out'), findsOneWidget);
    expect(find.text('To analyse it, play it and open Chords.'), findsOneWidget);
    await tester.tap(find.text('Detailed'));
    await tester.pumpAndSettle();
    // The one of 1:00:00 can be done; the two longer ones have no Detailed chords.
    expect(find.text('Analyse 1 song'), findsOneWidget);
    expect(find.text('2 songs over 1 hour are left out'), findsOneWidget);
  });

  testWidgets('an empty library opens no sheet', (tester) async {
    songs = [];
    await pump(tester);
    expect(find.text('There are no songs in your library yet'), findsOneWidget);
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    expect(find.text('Analyse'), findsNothing);
  });
}

/// The controller with the test's songs in place of the database's, which needs real time.
class _SongsFromTheTest extends LibraryChordsController {
  _SongsFromTheTest(this._songs);

  final List<SongWithChordModels> Function() _songs;

  @override
  LibraryChordsStatus build() {
    final service = ref.watch(libraryChordsServiceProvider);
    final statuses = service.statuses.listen((status) => state = status);
    ref.onDispose(statuses.cancel);
    unawaited(service.status().then((status) => state = status));
    return LibraryChordsStatus.none;
  }

  @override
  Future<void> start(ChordModel model, {required bool onlyWhileCharging}) => ref
      .read(libraryChordsServiceProvider)
      .start(
        [
          for (final song in _songs())
            if (song.durationMs <= 60 * Duration.millisecondsPerMinute)
              (mediaStoreId: song.mediaStoreId, durationMs: song.durationMs),
        ],
        model: model,
        onlyWhileCharging: onlyWhileCharging,
      );

  @override
  Future<void> stop() => ref.read(libraryChordsServiceProvider).stop();
}
