import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/selection/song_selection.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/core/widgets/empty_state.dart';
import 'package:music_player/data/chords/chords_settings.dart';
import 'package:music_player/data/chords/library_progressions.dart';
import 'package:music_player/data/chords/library_progressions_repository.dart';
import 'package:music_player/data/chords/own_progression.dart';
import 'package:music_player/data/chords/own_progressions_repository.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/features/library/library_seams.dart';
import 'package:music_player/features/library/library_song_row.dart';
import 'package:music_player/features/library/progression_songs_page.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/shared/song_lists/progression_words.dart';

import '../../core/ui_test_kit.dart';
import '../../data/chords/library_progressions_kit.dart';
import '../../data/chords/progression_test_kit.dart';
import '../../data/test_kit.dart';
import '../../shared/progressions/progressions_page_kit.dart' show savePicture;

final _l10n = AppLocalizationsEn();

class _FastSetting extends ChordsSettingsController {
  @override
  ChordsSettings build() => const ChordsSettings();
}

/// 1-2-3-4: no progression that Suzu knows, or its songs would show under that one's name.
const _eveningSteps = [OwnStep(1), OwnStep(2), OwnStep(3), OwnStep(4)];

/// None of the songs has it.
const _otherSteps = [OwnStep(1), OwnStep(2, accidental: -1), OwnStep(3)];

/// The real songs, chords and progressions of a small library.
void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late LibraryRepository library;
  late OwnProgressionsRepository own;
  late List<String> played;

  /// Paper Lanterns, Blue Static and Amber Coast have the axis; Quiet Harbour the turnaround.
  late List<int> ids;

  setUpAll(loadAppFonts);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  LibraryProgressions? progressions() => container.read(libraryProgressionsProvider).value;

  /// Opens the page of the id that [idOf] returns, which can add to the user's data first.
  Future<void> open(
    WidgetTester tester,
    Future<String> Function() idOf, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
    LibraryProgressions? fixed,
    bool hasFailed = false,
  }) async {
    usePhoneWindow(tester);
    db = inMemoryDatabase();
    addTearDown(() => tester.runAsync(db.close));
    played = [];
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        knownProgressionsProvider.overrideWithValue(realKnownProgressions),
        chordsSettingsProvider.overrideWith(_FastSetting.new),
        libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
        playerServiceProvider.overrideWithValue(FakePlayerService()),
        if (fixed != null) libraryProgressionsProvider.overrideWith((ref) => Stream.value(fixed)),
        if (hasFailed) hasProgressionsFailedProvider.overrideWithValue(true),
        librarySongActionsProvider.overrideWithValue(
          LibrarySongActions(
            playSongs: (ids, {startIndex = 0, listName, source, listKey}) =>
                played.add('play $ids from $startIndex: $listName, ${source?.name}, $listKey'),
            shuffleSongs:
                (
                  context,
                  ids, {
                  listName,
                  isWholeLibrary = false,
                  withOptions = false,
                  source,
                  listId,
                  listKey,
                }) async => played.add(
                  'shuffle $ids options $withOptions: $listName, ${source?.name}, $listKey',
                ),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    library = container.read(libraryRepositoryProvider);
    own = container.read(ownProgressionsRepositoryProvider);
    final id = (await tester.runAsync(() async {
      ids = await seedSongs(db, [
        scannedSong(1, title: 'Paper Lanterns', artist: 'Made-up Band', album: 'Night Market'),
        scannedSong(2, title: 'Blue Static', artist: 'Made-up Band', album: 'Night Market'),
        scannedSong(3, title: 'Quiet Harbour', artist: 'Imaginary Duo', album: 'Harbour Lights'),
        scannedSong(4, title: 'Amber Coast', artist: 'Pretend Singer', album: 'Tide'),
        scannedSong(5, title: 'Neon Orchard', artist: 'Pretend Singer', album: 'Tide'),
      ]);
      for (final index in [0, 1, 3]) {
        await seedChords(db, ids[index], times(12, 'C G Am F'));
      }
      await seedChords(db, ids[2], times(12, 'C Am Dm G'));
      return idOf();
    }))!;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: themedApp(
          ProgressionSongsPage(id),
          brightness: brightness,
          textScale: textScale,
          disableAnimations: true,
        ),
      ),
    );
    await settle(tester);
  }

  List<int> shown(WidgetTester tester) => [
    for (final row in tester.widgetList<LibrarySongRow>(find.byType(LibrarySongRow))) row.song.id,
  ];

  EmptyState emptyState(WidgetTester tester) => tester.widget(find.byType(EmptyState));

  test('headings: name with numbers, or the numbers with what tells them apart', () {
    ({String title, String? detail}) heading(String id) =>
        progressionHeading(_l10n, id, realKnownProgressions);
    expect(heading('axis'), (title: 'Axis progression', detail: '1-5-6-4'));
    expect(heading('loop-1-4-6m-5'), (title: '1-4-6-5', detail: null));
    final twins = [
      for (final progression in realKnownProgressions)
        if (!progression.hasUsualName && progression.numbers == '1-3-6-4')
          heading(progression.name),
    ];
    expect(twins, [(title: '1-3-6-4', detail: 'major 3'), (title: '1-3-6-4', detail: 'minor 3')]);
  });

  testWidgets('the songs by title, as many as the page Chord progressions counts', (tester) async {
    await open(tester, () async => 'axis');
    expect(shown(tester), [ids[3], ids[1], ids[0]]);
    expect(progressions()!.songCountsByName['axis'], 3);
    expect(find.text('Axis progression'), findsWidgets);
    expect(find.text('1-5-6-4 · 3 songs'), findsOneWidget);
  });

  testWidgets('Play, a tap on a song and Shuffle say which progression it is', (tester) async {
    await open(tester, () async => 'axis');
    final all = [ids[3], ids[1], ids[0]];
    await tester.tap(find.text('Play'));
    await tester.tap(find.text('Blue Static'));
    await tester.tap(find.bySemanticsLabel('Shuffle'));
    expect(played, [
      'play $all from 0: Axis progression, progression, axis',
      'play $all from 1: Axis progression, progression, axis',
      'shuffle $all options false: Axis progression, progression, axis',
    ]);
  });

  testWidgets('a song that leaves the phone or changes its title', (tester) async {
    await open(tester, () async => 'axis');
    await tester.runAsync(() => library.setSongsMissing([ids[3]], isMissing: true));
    await settle(tester);
    expect(shown(tester), [ids[1], ids[0]]);
    expect(find.text('1-5-6-4 · 2 songs'), findsOneWidget);
    await tester.runAsync(
      () => library.updateSongRows({ids[0]: const SongsCompanion(title: Value('A Paper Lantern'))}),
    );
    await settle(tester);
    expect(shown(tester), [ids[0], ids[1]]);
  });

  testWidgets('a long press selects in this list', (tester) async {
    await open(tester, () async => 'axis');
    await tester.longPress(find.text('Blue Static'));
    await tester.pumpAndSettle();
    final selection = container.read(songSelectionProvider);
    expect(selection.listKey, (ListSource.progression, 'axis'));
    expect(selection.selectedIds, [ids[1]]);
    expect(selection.listSongIds, [ids[3], ids[1], ids[0]]);
  });

  testWidgets('one that no song has', (tester) async {
    await open(tester, () async => 'lament');
    expect(shown(tester), isEmpty);
    expect(emptyState(tester).title, _l10n.progressionSongsNone);
    expect(emptyState(tester).message, isNull);
    expect(find.text('Play'), findsNothing);
  });

  for (final hasFailed in [false, true]) {
    testWidgets('no songs while some wait (failed: $hasFailed): never "none"', (tester) async {
      await open(
        tester,
        () async => 'lament',
        fixed: const LibraryProgressions(namesBySongId: {}, waitingSongIds: {1, 2}),
        hasFailed: hasFailed,
      );
      expect(emptyState(tester).title, _l10n.progressionSongsNotYet);
      expect(
        emptyState(tester).message,
        hasFailed ? _l10n.progressionFailed(2) : _l10n.progressionWorkingOut,
      );
      expect(find.textContaining('0 songs'), findsNothing);
      expect(find.text(_l10n.songCount(0)), findsNothing);
    });
  }

  testWidgets("the user's own: renamed, other steps, deleted and Undo", (tester) async {
    late OwnProgression evening;
    await open(tester, () async {
      evening = await own.add('Slow evening', _eveningSteps);
      for (final index in [0, 1]) {
        await seedChords(db, ids[index], times(12, 'C Dm Em F'));
      }
      return evening.id;
    });
    expect(find.text('Slow evening'), findsWidgets);
    expect(shown(tester), [ids[1], ids[0]]);

    await tester.runAsync(() => own.change(evening, 'Late evening', _eveningSteps));
    await settle(tester);
    expect(find.text('Slow evening'), findsNothing);
    expect(find.text('Late evening'), findsWidgets);
    expect(shown(tester), [ids[1], ids[0]]);

    await tester.runAsync(() => own.delete(evening));
    await settle(tester);
    expect(find.text('Late evening'), findsWidgets, reason: 'the heading stays');
    expect(find.text('1-2-3-4'), findsOneWidget);
    expect(emptyState(tester).title, _l10n.progressionSongsDeleted);
    expect(shown(tester), isEmpty);
    expect(find.text('Play'), findsNothing);

    await tester.runAsync(() => own.putBack(evening));
    await settle(tester);
    expect(find.text('Slow evening'), findsWidgets);
    expect(shown(tester), [ids[1], ids[0]]);

    await tester.runAsync(() => own.change(evening, 'Slow evening', _otherSteps));
    await settle(tester);
    expect(find.text('1-♭2-3'), findsOneWidget);
    expect(emptyState(tester).title, _l10n.progressionSongsNone);
  });

  for (final variant in themeVariants) {
    testWidgets('looks: songs page (${variant.name})', (tester) async {
      await open(
        tester,
        () async => 'axis',
        brightness: variant.brightness,
        textScale: variant.textScale,
      );
      await savePicture(tester, 'songs-${variant.name.replaceAll(RegExp('[ %]+'), '-')}');
      expect(tester.takeException(), isNull);
      await expectAccessibleTapTargets(tester);
    });
  }

  testWidgets('looks: deleted while open', (tester) async {
    late OwnProgression evening;
    await open(tester, () async => (evening = await own.add('Slow evening', _eveningSteps)).id);
    await tester.runAsync(() => own.delete(evening));
    await settle(tester);
    await savePicture(tester, 'songs-deleted');
    expect(tester.takeException(), isNull);
  });
}
