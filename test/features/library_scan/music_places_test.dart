import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart' hide MusicFolder;
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/data/settings/music_places_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/library_scan/library_scan_view_model.dart';
import 'package:music_player/features/library_scan/music_folder_choices.dart';
import 'package:music_player/features/library_scan/music_folder_picker_step.dart';
import 'package:music_player/features/library_scan/music_folders_page.dart';
import 'package:music_player/features/library_scan/music_place_changes.dart';
import 'package:music_player/features/library_scan/music_places.dart';
import 'package:music_player/features/library_scan/not_music_folder_hints.dart';
import 'package:music_player/features/settings/backup/per_phone_settings.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/music_folder_rules.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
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
  late InMemorySettingsStore settings;

  setUpAll(loadAppFonts);
  setUp(() {
    db = inMemoryDatabase();
    library = FakeLibraryService(songs: _songs, isPermissionGranted: true);
    settings = InMemorySettingsStore();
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

    test(
      'a folder already inside a place is not added again, and Music cannot be removed',
      () async {
        final container = ProviderContainer(overrides: overrides());
        addTearDown(container.dispose);
        final places = container.read(musicPlacesProvider);
        expect(await places.add('Music/Pop/'), isFalse);
        expect(await places.add('MUSIC/'), isFalse);
        await places.remove('Music/');
        expect(await places.all(), defaultMusicPlaces);
      },
    );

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

  test('the added places are per phone: a backup never holds them', () {
    expect(isPerPhoneSetting(MusicPlacesStore.addedKey), isTrue);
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
      await tester.pumpAndSettle();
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
      await tester.pumpAndSettle();
      expect(find.text('Podcasts'), findsNothing);
      expect(find.text('Stopped looking in Podcasts'), findsOneWidget);
      expect(await tester.runAsync(libraryTitles), isNot(contains('Made-up song 4')));

      await tester.tap(find.text('Undo'));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(find.text('Podcasts'), findsOneWidget);
      expect(await tester.runAsync(libraryTitles), contains('Made-up song 4'));
    });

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

    Future<void> addPodcasts(WidgetTester tester) async {
      await openPage(tester);
      library.pickedPlaces.add('Podcasts/');
      await tester.tap(find.text('Add a folder'));
      await settle(tester);
      expect(await tester.runAsync(libraryTitles), contains('Made-up song 4'));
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
      await tester.pumpAndSettle();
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
      expect(find.text('Empty is already one of the places.'), findsOneWidget);
      expect(find.text('Pick again'), findsOneWidget);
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
      expect(find.text('Other places'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Add folder'), 200);

      library.pickedPlaces.add('Podcasts/');
      await tester.tap(find.text('Add folder'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
      expect(find.text('Now also looking in Podcasts. 2 songs found there.'), findsOneWidget);
      expect(find.text('Podcasts'), findsOneWidget);
      // Nothing is scanned at the first start.
      expect(await tester.runAsync(libraryTitles), isEmpty);

      await tester.tap(find.byTooltip('Stop looking in Podcasts'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
      expect(find.text('Stopped looking in Podcasts'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
      expect(find.text('Podcasts'), findsOneWidget);
    });
  });
}
