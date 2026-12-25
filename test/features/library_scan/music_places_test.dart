import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/delete/place_undo_card.dart';
import 'package:music_player/data/database/app_database.dart' hide MusicFolder;
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/data/settings/music_places_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/features/library_scan/library_scan_view_model.dart';
import 'package:music_player/features/library_scan/music_folder_choices.dart';
import 'package:music_player/features/library_scan/music_folder_picker_state.dart';
import 'package:music_player/features/library_scan/music_folder_picker_step.dart';
import 'package:music_player/features/library_scan/music_folder_picker_view_model.dart';
import 'package:music_player/features/library_scan/music_folders_page.dart';
import 'package:music_player/features/library_scan/music_place_changes.dart';
import 'package:music_player/features/library_scan/music_places.dart';
import 'package:music_player/features/library_scan/not_music_folder_hints.dart';
import 'package:music_player/features/settings/backup/per_phone_settings.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/music_folder_rules.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/double_tap.dart';
import '../../core/ui_test_kit.dart';
import '../../data/settings/full_settings_store.dart';
import '../../data/test_kit.dart';
import 'scan_test_kit.dart';

// Made-up songs: two in Music, one in Download, two in Podcasts, one in Audiobooks.
final _songs = [
  songRecord(1),
  songRecord(2, folder: 'Music/Pop/'),
  songRecord(3, folder: 'Download/'),
  songRecord(4, folder: 'Podcasts/Show/'),
  songRecord(5, folder: 'Podcasts/'),
  songRecord(6, folder: 'Audiobooks/'),
];

void main() {
  late AppDatabase db;
  late FakeLibraryService library;
  late FullSettingsStore settings;

  setUpAll(loadAppFonts);
  setUp(() {
    db = inMemoryDatabase();
    library = FakeLibraryService(songs: _songs, isPermissionGranted: true);
    settings = FullSettingsStore();
  });
  tearDown(() => db.close());

  List<Override> overrides() => [
    databaseProvider.overrideWithValue(db),
    libraryServiceProvider.overrideWithValue(library),
    sharedSettingsStoreProvider.overrideWithValue(settings),
    notMusicFolderHintsProvider.overrideWithValue(const AsyncData(NotMusicFolderHints.none)),
  ];

  Future<Set<String>> libraryTitles() async => {
    for (final song in await db.select(db.songs).get())
      if (!song.isMissing) song.title,
  };

  group('the scan looks only in the places', () {
    test('a new install finds Music and Download, not Podcasts or Audiobooks', () async {
      final container = ProviderContainer(overrides: overrides());
      addTearDown(container.dispose);
      // First start: everything listed is ticked, then saved.
      await container.read(libraryScanServiceProvider).scanPickedFolders();
      // Nothing was chosen yet at the first start, so nothing is scanned until the user picks.
      expect(await libraryTitles(), isEmpty);

      final listed = await container
          .read(musicPlacesProvider)
          .filter(await library.listMusicFolders());
      expect(
        {for (final folder in listed) folder.relativePath},
        {'Music/', 'Music/Pop/', 'Download/'},
      );
    });

    test('after "Add a folder", the folder and its subfolders are listed', () async {
      final container = ProviderContainer(overrides: overrides());
      addTearDown(container.dispose);
      final places = container.read(musicPlacesProvider);
      expect(await places.add('podcasts'), isTrue);
      expect(await places.added(), ['podcasts/']);
      final listed = await places.filter(await library.listMusicFolders());
      expect(
        {for (final folder in listed) folder.relativePath},
        {'Music/', 'Music/Pop/', 'Download/', 'Podcasts/', 'Podcasts/Show/'},
      );
    });

    test('a folder already inside a place is not added again', () async {
      final container = ProviderContainer(overrides: overrides());
      addTearDown(container.dispose);
      final places = container.read(musicPlacesProvider);
      expect(await places.add('Music/Pop/'), isFalse);
      expect(await places.add('MUSIC/'), isFalse);
      expect(await places.all(), defaultMusicPlaces);
    });

    test('Music and Download can be removed and come back', () async {
      final container = ProviderContainer(overrides: overrides());
      addTearDown(container.dispose);
      final places = container.read(musicPlacesProvider);
      await places.remove('Music/');
      expect(await places.all(), ['Download/']);
      await places.remove('Download/');
      expect(await places.all(), isEmpty);
      expect(await places.filter(await library.listMusicFolders()), isEmpty);

      // A folder inside a removed place is a place of its own.
      expect(await places.add('Music/Pop/'), isTrue);
      final listed = await places.filter(await library.listMusicFolders());
      expect([for (final folder in listed) folder.relativePath], ['Music/Pop/']);

      // The folder picker may write it in another case.
      expect(await places.add('music/'), isTrue);
      expect(await places.add('Download/'), isTrue);
      expect(await places.all(), ['Music/', 'Download/', 'Music/Pop/']);
    });

    test('Undo puts a removed folder back where it was in the list', () async {
      final container = ProviderContainer(overrides: overrides());
      addTearDown(container.dispose);
      final places = container.read(musicPlacesProvider);
      for (final place in ['Podcasts/', 'Audiobooks/', 'Radio/']) {
        await places.add(place);
      }
      final index = await places.remove('Audiobooks/');
      expect(index, 1);
      expect(await places.added(), ['Podcasts/', 'Radio/']);
      await places.add('Audiobooks/', at: index);
      expect(await places.added(), ['Podcasts/', 'Audiobooks/', 'Radio/']);
      // Music and Download keep their own place, so they give none.
      expect(await places.remove('Music/'), isNull);
    });

    test('playlists, hearts, ratings and plays of Music’s songs survive remove and Undo', () async {
      final container = ProviderContainer(overrides: overrides());
      addTearDown(container.dispose);
      final listed = await container
          .read(musicPlacesProvider)
          .filter(await library.listMusicFolders());
      await container.read(musicFolderChoicesProvider).save(listed, {
        for (final folder in listed) folder.path,
      });
      final scans = container.read(libraryScanProvider.notifier);
      await scans.scan();
      final song = (await db.select(db.songs).get()).firstWhere((s) => s.title == 'Made-up song 2');
      final playlists = container.read(playlistRepositoryProvider);
      final playlistId = await playlists.createWithSongs('Road trip', [song.id]);
      await db
          .into(db.favourites)
          .insert(FavouritesCompanion.insert(songId: Value(song.id), addedAt: DateTime(2026)));
      await db
          .into(db.ratings)
          .insert(
            RatingsCompanion.insert(songId: Value(song.id), stars: 4, ratedAt: DateTime(2026)),
          );
      await db
          .into(db.playEvents)
          .insert(
            PlayEventsCompanion.insert(
              songId: song.id,
              startedAt: DateTime(2026),
              playedMs: 1000,
              outcome: PlayOutcome.completed,
            ),
          );
      Future<List<Object>> kept() async => [
        await db.select(db.playlistSongs).get(),
        await db.select(db.favourites).get(),
        await db.select(db.ratings).get(),
        await db.select(db.playEvents).get(),
      ];
      final before = await kept();

      final changes = container.read(musicPlaceChangesProvider);
      await changes.remove('Music/');
      await scans.scanAfterChange();
      expect(await libraryTitles(), {'Made-up song 3'});
      expect(await playlists.presentSongIds(playlistId), isEmpty, reason: 'hidden meanwhile');
      expect(await kept(), before);

      await changes.add('Music/');
      await scans.scanAfterChange();
      expect(await libraryTitles(), {'Made-up song 1', 'Made-up song 2', 'Made-up song 3'});
      expect(await playlists.presentSongIds(playlistId), [song.id]);
      expect(await kept(), before);
    });

    test('removing a place takes its songs out of the next scan', () async {
      final container = ProviderContainer(overrides: overrides());
      addTearDown(container.dispose);
      final places = container.read(musicPlacesProvider);
      await places.add('Podcasts/');
      // The user chose all listed folders once, as the first start does.
      final picker = container.read(libraryScanServiceProvider);
      final listed = await places.filter(await library.listMusicFolders());
      await LibraryRepository(db, DateTime.now).setPickedFolders([
        for (final folder in listed)
          PickedFolder(path: folder.path, relativePath: folder.relativePath),
      ]);
      await picker.scanPickedFolders();
      expect(await libraryTitles(), containsAll(['Made-up song 4', 'Made-up song 5']));
      expect(await libraryTitles(), isNot(contains('Made-up song 6')));

      await places.remove('Podcasts/');
      await picker.scanPickedFolders();
      expect(await libraryTitles(), {'Made-up song 1', 'Made-up song 2', 'Made-up song 3'});
    });
  });

  test(
    'only Music and Download: no longer once a folder is added or one of them removed',
    () async {
      final container = ProviderContainer(overrides: overrides());
      addTearDown(container.dispose);
      final changes = container.read(musicPlaceChangesProvider);
      container.listen(looksOnlyInMusicAndDownloadProvider, (_, _) {});
      Future<bool> onlyThose() => container.read(looksOnlyInMusicAndDownloadProvider.future);

      expect(await onlyThose(), isTrue);
      await changes.add('Podcasts/');
      expect(await onlyThose(), isFalse);
      await changes.remove('Podcasts/');
      expect(await onlyThose(), isTrue);
      await changes.remove('Download/');
      expect(await onlyThose(), isFalse);
    },
  );

  test('a place changed while a scan runs is scanned after it', () async {
    final container = ProviderContainer(overrides: overrides());
    addTearDown(container.dispose);
    await container.read(musicPlacesProvider).add('Podcasts/');
    final listed = await container
        .read(musicPlacesProvider)
        .filter(await library.listMusicFolders());
    await container.read(musicFolderChoicesProvider).save(listed, {for (final f in listed) f.path});
    await container.read(libraryScanProvider.notifier).scan();

    final changes = container.read(musicPlaceChangesProvider);
    await changes.remove('Podcasts/'); // Its scan still runs.
    await changes.add('Podcasts/');
    await container.read(libraryScanProvider.notifier).scanAfterChange();
    expect(await libraryTitles(), contains('Made-up song 4'));
  });

  group('the first run with this feature', () {
    test(
      'a current user keeps songs outside Music and Download: their top folders are added',
      () async {
        await LibraryRepository(db, DateTime.now).setPickedFolders([
          const PickedFolder(path: '/s/Music/Pop', relativePath: 'Music/Pop/'),
          const PickedFolder(path: '/s/Podcasts/Show', relativePath: 'Podcasts/Show/'),
          const PickedFolder(path: '/s/Podcasts', relativePath: 'Podcasts/'),
          const PickedFolder(path: '/s/Audiobooks', relativePath: 'Audiobooks/'),
          const PickedFolder(path: '/s/Download', relativePath: 'Download/'),
        ]);
        final container = ProviderContainer(overrides: overrides());
        addTearDown(container.dispose);
        expect(await container.read(musicPlacesProvider).added(), ['Audiobooks/', 'Podcasts/']);
        // Saved, so a later change of the picked folders does not add places again.
        expect(await container.read(musicPlacesStoreProvider).read(), ['Audiobooks/', 'Podcasts/']);
      },
    );

    test('a current user with songs only in Music and Download adds nothing', () async {
      await LibraryRepository(
        db,
        DateTime.now,
      ).setPickedFolders([const PickedFolder(path: '/s/Music', relativePath: 'Music/')]);
      final container = ProviderContainer(overrides: overrides());
      addTearDown(container.dispose);
      expect(await container.read(musicPlacesProvider).added(), isEmpty);
    });

    test('a new install starts with Music and Download only, and saves that', () async {
      final container = ProviderContainer(overrides: overrides());
      addTearDown(container.dispose);
      expect(await container.read(musicPlacesProvider).added(), isEmpty);
      expect(await container.read(musicPlacesStoreProvider).read(), isEmpty);
    });
  });

  test('the places are per phone: a backup never holds them', () {
    expect(isPerPhoneSetting(MusicPlacesStore.addedKey), isTrue);
    expect(isPerPhoneSetting(MusicPlacesStore.removedKey), isTrue);
  });

  group('Settings › Music folders', () {
    Future<void> openPage(
      WidgetTester tester, {
      Brightness brightness = Brightness.light,
      double textScale = 1,
    }) async {
      usePhoneWindow(tester);
      await tester.runAsync(() async {
        final listed = await library.listMusicFolders();
        await LibraryRepository(db, DateTime.now).setPickedFolders([
          for (final folder in listed)
            if (folder.relativePath.startsWith('Music') ||
                folder.relativePath.startsWith('Download'))
              PickedFolder(path: folder.path, relativePath: folder.relativePath),
        ]);
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: overrides(),
          child: themedApp(const MusicFoldersPage(), brightness: brightness, textScale: textScale),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    for (final variant in themeVariants) {
      testWidgets('shows the places with their song counts in ${variant.name}', (tester) async {
        await openPage(tester, brightness: variant.brightness, textScale: variant.textScale);
        expect(find.text('Places to look for music'), findsOneWidget);
        expect(find.text('Internal storage · 2 songs'), findsOneWidget); // Music
        expect(find.text('Internal storage · 1 song'), findsOneWidget); // Download
        expect(find.text('Add a folder'), findsOneWidget);
        expect(find.text('Podcasts'), findsNothing);
        await expectAccessibleTapTargets(tester);
      });
    }

    testWidgets('Add a folder adds the picked folder; × removes it, and Undo brings it back', (
      tester,
    ) async {
      await openPage(tester);
      library.pickedPlaces.add('Podcasts/');
      await tester.tap(find.text('Add a folder'));
      await settle(tester);
      await pumpMessage(tester);
      expect(find.text('Podcasts'), findsOneWidget);
      expect(find.text('2 songs'), findsOneWidget);
      expect(find.text('Now also looking in Podcasts. 2 songs found.'), findsOneWidget);
      expect(
        await tester.runAsync(() => settings.read()),
        containsPair(MusicPlacesStore.addedKey, ['Podcasts/']),
      );
      // The scan that follows brings the songs in.
      expect(
        await tester.runAsync(libraryTitles),
        containsAll(['Made-up song 4', 'Made-up song 5']),
      );

      await tester.tap(find.byTooltip('Stop looking in Podcasts'));
      await settle(tester);
      expect(find.text('Podcasts'), findsNothing);
      expect(find.text('Stopped looking in Podcasts', findRichText: true), findsOneWidget);
      expect(find.byType(IconUndoCard), findsOneWidget);
      expect(await tester.runAsync(libraryTitles), isNot(contains('Made-up song 4')));

      await tester.tap(find.text('Undo'));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(find.text('Podcasts'), findsOneWidget);
      expect(await tester.runAsync(libraryTitles), contains('Made-up song 4'));
    });

    Future<void> addPodcasts(WidgetTester tester) async {
      await openPage(tester);
      library.pickedPlaces.add('Podcasts/');
      await tester.tap(find.text('Add a folder'));
      await settle(tester);
      expect(await tester.runAsync(libraryTitles), contains('Made-up song 4'));
    }

    testWidgets('Undo of × on a full phone says so, and Try again brings the folder back', (
      tester,
    ) async {
      await addPodcasts(tester);
      await pumpMessage(tester);
      await tester.tap(find.byTooltip('Stop looking in Podcasts'));
      await settle(tester);
      expect(await tester.runAsync(libraryTitles), isNot(contains('Made-up song 4')));
      settings.isFull = true;
      await tester.tap(find.text('Undo'));
      await settle(tester);
      await pumpMessage(tester);
      expect(find.text('Couldn’t undo.'), findsOneWidget);
      settings.isFull = false;
      await tester.tap(find.text('Try again'));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(find.text('Couldn’t undo.'), findsNothing);
      expect(find.text('Podcasts'), findsOneWidget);
      expect(await tester.runAsync(libraryTitles), contains('Made-up song 4'));
    });

    testWidgets('× on a full phone says so, and the folder stays, also after a later save', (
      tester,
    ) async {
      await addPodcasts(tester);
      await pumpMessage(tester);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      settings.isFull = true;
      await tester.tap(find.byTooltip('Stop looking in Podcasts'));
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Couldn’t save. Nothing was changed.'), findsOneWidget);
      expect(find.text('Podcasts'), findsOneWidget);
      settings.isFull = false;
      // Any other setting is saved later.
      final container = ProviderScope.containerOf(tester.element(find.byType(MusicFoldersPage)));
      await tester.runAsync(() => container.read(keyValueSettingsProvider).write('other', 1));
      expect(settings.saved[MusicPlacesStore.addedKey], ['Podcasts/']);
    });

    testWidgets('a double tap on × takes out one place', (tester) async {
      await openPage(tester);
      await doubleTap(tester, find.byTooltip('Stop looking in Music'));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Stop looking in Music'), findsNothing);
      expect(find.byTooltip('Stop looking in Download'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 6));
    });

    /// Lets the Undo card fill up and go.
    Future<void> waitOutUndoCard(WidgetTester tester) async {
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.byType(IconUndoCard), findsNothing, reason: 'the card goes after 5 s');
    }

    testWidgets('× removes Music with the Undo card, and Undo brings it back', (tester) async {
      await openPage(tester);
      await tester.tap(find.byTooltip('Stop looking in Music'));
      await settle(tester);
      expect(find.text('Stopped looking in Music', findRichText: true), findsOneWidget);
      expect(find.byTooltip('Stop looking in Music'), findsNothing);
      expect(await tester.runAsync(libraryTitles), {'Made-up song 3'});
      expect(
        await tester.runAsync(() => settings.read()),
        containsPair(MusicPlacesStore.removedKey, ['Music/']),
      );
      expect(
        find.text('The app doesn’t look in Music now, so its songs are out. They are not deleted.'),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsLabel('Undo: look in Music again'));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Stop looking in Music'), findsOneWidget);
      expect(await tester.runAsync(libraryTitles), contains('Made-up song 2'));
    });

    testWidgets('Music off and no other place with songs: the card says why there are none', (
      tester,
    ) async {
      await openPage(tester);
      await tester.tap(find.byTooltip('Stop looking in Download'));
      await settle(tester);
      await waitOutUndoCard(tester);
      await tester.tap(find.byTooltip('Stop looking in Music'));
      await settle(tester);
      await waitOutUndoCard(tester);
      expect(await tester.runAsync(libraryTitles), isEmpty);
      expect(find.text('0'), findsOneWidget);
      expect(find.text('songs in your library'), findsOneWidget);
      expect(
        find.text('The app doesn’t look in Music now, so its songs are out. They are not deleted.'),
        findsOneWidget,
      );
      expect(find.text('Tick all folders'), findsNothing);
    });

    for (final isSaved in [true, false]) {
      testWidgets('Undo of × leaves a folder unticked, its tick ${isSaved ? '' : 'not '}saved', (
        tester,
      ) async {
        MusicFolderPickerLoaded page() =>
            ProviderScope.containerOf(
                  tester.element(find.byType(MusicFoldersPage)),
                ).read(musicFolderPickerProvider)
                as MusicFolderPickerLoaded;
        Set<String> ticked() => {
          for (final folder in page().folders)
            if (page().tickedPaths.contains(folder.path)) folder.relativePath,
        };

        await openPage(tester);
        await tester.scrollUntilVisible(find.text('Pop'), 200);
        await tester.tap(find.text('Pop'));
        await tester.pumpAndSettle();
        if (isSaved) {
          await tester.tap(find.text('Rescan with these folders'));
          await settle(tester);
          await tester.pumpAndSettle();
          expect(await tester.runAsync(libraryTitles), isNot(contains('Made-up song 2')));
        }
        await tester.scrollUntilVisible(find.byTooltip('Stop looking in Music'), -200);
        await tester.tap(find.byTooltip('Stop looking in Music'));
        await settle(tester);
        expect(ticked(), {'Download/'});

        await tester.tap(find.bySemanticsLabel('Undo: look in Music again'));
        await settle(tester);
        await tester.pumpAndSettle();
        expect(ticked(), {'Music/', 'Download/'});
        expect(page().hasUnsavedChanges, !isSaved);

        // A folder that is really new is ticked.
        library.pickedPlaces.add('Podcasts/');
        await tester.tap(find.text('Add a folder'));
        await settle(tester);
        await tester.pumpAndSettle();
        expect(ticked(), {'Music/', 'Download/', 'Podcasts/', 'Podcasts/Show/'});
      });
    }

    testWidgets('no "Add … back" row: Add a folder offers Download back in its sheet', (
      tester,
    ) async {
      await openPage(tester);
      await tester.tap(find.byTooltip('Stop looking in Download'));
      await settle(tester);
      await waitOutUndoCard(tester);
      expect(await tester.runAsync(libraryTitles), isNot(contains('Made-up song 3')));
      expect(find.text('Add Download back'), findsNothing, reason: 'no row for it');
      expect(find.text('Add a folder'), findsOneWidget);

      await tester.tap(find.text('Add a folder'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Download is off the list, and Android’s folder picker can’t choose it. Add it back '
          'here, or choose another folder.',
        ),
        findsOneWidget,
      );
      expect(find.text('Choose a folder'), findsOneWidget);
      await tester.tap(find.text('Add Download back'));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(find.text('Looking in Download again.'), findsOneWidget);
      expect(find.byTooltip('Stop looking in Download'), findsOneWidget);
      expect(await tester.runAsync(libraryTitles), contains('Made-up song 3'));

      // With nothing off the list, Add a folder opens Android's picker at once.
      library.pickedPlaces.add('Podcasts/');
      await tester.tap(find.text('Add a folder'));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(find.text('Choose a folder'), findsNothing);
      expect(find.text('Podcasts'), findsOneWidget);
    });

    testWidgets('with Music off, the sheet offers Music back with its own line', (tester) async {
      await tester.runAsync(
        () => settings.write({
          MusicPlacesStore.removedKey: ['Music/'],
        }),
      );
      await openPage(tester);
      await tester.tap(find.text('Add a folder'));
      await tester.pumpAndSettle();
      expect(
        find.text('Music is off the list. Add it back here, or choose another folder.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Add Music back'));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(find.text('Looking in Music again.'), findsOneWidget);
      expect(find.byTooltip('Stop looking in Music'), findsOneWidget);
    });

    for (final variant in themeVariants) {
      testWidgets('with every place removed the page is empty, in ${variant.name}', (tester) async {
        await tester.runAsync(
          () => settings.write({
            MusicPlacesStore.removedKey: ['Music/', 'Download/'],
          }),
        );
        await openPage(tester, brightness: variant.brightness, textScale: variant.textScale);
        expect(find.text('Add Music back'), findsNothing);
        await expectAccessibleTapTargets(tester);
        await tester.scrollUntilVisible(
          find.textContaining('The app found no songs in the places where it looks.'),
          200,
        );
        expect(tester.takeException(), isNull);

        // The sheet offers both back; picking Music in Android's folder picker brings it back too.
        library.pickedPlaces.add('Music/');
        await tester.scrollUntilVisible(find.text('Add a folder'), -200);
        await tester.tap(find.text('Add a folder'));
        await tester.pumpAndSettle();
        expect(find.text('Add Music back'), findsOneWidget);
        expect(find.text('Add Download back'), findsOneWidget);
        expect(find.textContaining('Music and Download are off the list'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Choose a folder'));
        await settle(tester);
        await tester.pumpAndSettle();
        expect(find.text('Looking in Music again.'), findsOneWidget);
        expect(find.byTooltip('Stop looking in Music'), findsOneWidget);
      });
    }

    Future<void> leavePage(WidgetTester tester) async {
      unawaited(
        tester
            .state<NavigatorState>(find.byType(Navigator).first)
            .pushReplacement(MaterialPageRoute<void>(builder: (_) => const Scaffold())),
      );
      for (var i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byType(MusicFoldersPage), findsNothing);
    }

    testWidgets('Undo of "Now also looking in" works after the page has closed', (tester) async {
      await addPodcasts(tester);
      await leavePage(tester);
      await tester.tap(find.text('Undo'));
      await settle(tester);
      expect(await tester.runAsync(libraryTitles), isNot(contains('Made-up song 4')));
      await tester.pumpAndSettle();
    });

    testWidgets('Undo of "Stopped looking in" works after the page has closed', (tester) async {
      await addPodcasts(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Stop looking in Podcasts'));
      await settle(tester);
      expect(await tester.runAsync(libraryTitles), isNot(contains('Made-up song 4')));
      await leavePage(tester);
      await tester.tap(find.text('Undo'));
      await settle(tester);
      expect(await tester.runAsync(libraryTitles), contains('Made-up song 4'));
      await tester.pumpAndSettle();
    });

    testWidgets('Pick again works after the page has closed', (tester) async {
      await openPage(tester);
      library.pickedPlaces
        ..add(const MusicPlaceNotSupportedException())
        ..add('Podcasts/');
      await tester.tap(find.text('Add a folder'));
      await settle(tester);
      await leavePage(tester);
      await tester.tap(find.text('Pick again'));
      await settle(tester);
      expect(find.text('Now also looking in Podcasts. 2 songs found.'), findsOneWidget);
      expect(await tester.runAsync(libraryTitles), contains('Made-up song 4'));
      await tester.pumpAndSettle();
    });

    testWidgets('a folder with no songs says so, and a folder that cannot be used is explained', (
      tester,
    ) async {
      await openPage(tester);
      library.pickedPlaces
        ..add('Empty/')
        ..add(const MusicPlaceNotSupportedException());
      await tester.tap(find.text('Add a folder'));
      await settle(tester);
      await pumpMessage(tester);
      expect(find.text('No songs found yet'), findsOneWidget);
      expect(find.text('Now also looking in Empty. No new songs found.'), findsOneWidget);

      await tester.tap(find.text('Add a folder'));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(
        find.text('That folder can’t be used. Pick a folder on phone storage or an SD card.'),
        findsOneWidget,
      );

      library.pickedPlaces.add('Empty/');
      await tester.tap(find.text('Pick again'));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(
        find.text('The app already looks in Empty, but found no songs there.'),
        findsOneWidget,
      );
      expect(find.text('Pick again'), findsOneWidget);

      library.pickedPlaces.add('Music/');
      await tester.tap(find.text('Pick again'));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(
        find.textContaining(RegExp(r'^The app already looks in Music and found \d+ songs? there')),
        findsOneWidget,
      );
    });
  });

  group('first start › Pick music folders › Other places', () {
    testWidgets('Add folder shows the folder with ×, and × offers Undo', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: overrides(),
          child: themedApp(
            MusicFolderPickerStep(
              header: const Text('Pick'),
              continueLabel: 'Continue',
              onSaved: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Other places'),
        findsNothing,
        reason: 'the card shows once a folder is added',
      );
      await tester.scrollUntilVisible(find.text('Add folder'), 200);

      library.pickedPlaces.add('Podcasts/');
      await tester.tap(find.text('Add folder'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await pumpMessage(tester);
      expect(find.text('Now also looking in Podcasts. 2 songs found there.'), findsOneWidget);
      expect(find.text('Podcasts'), findsOneWidget);
      expect(find.text('Other places'), findsOneWidget);
      // Nothing is scanned at the first start.
      expect(await tester.runAsync(libraryTitles), isEmpty);

      await tester.tap(find.byTooltip('Stop looking in Podcasts'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Stopped looking in Podcasts', findRichText: true), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
      expect(find.text('Podcasts'), findsOneWidget);
    });
  });
}
