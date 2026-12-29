import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/page_bar.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/features/library_scan/library_scan_view_model.dart';
import 'package:music_player/features/library_scan/music_access_lost_banner.dart';
import 'package:music_player/features/library_scan/music_folder_picker_step.dart';
import 'package:music_player/features/library_scan/music_folders_page.dart';
import 'package:music_player/features/library_scan/not_music_folder_hints.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/double_tap.dart';
import '../../core/ui_test_kit.dart';
import '../../core/widgets/scrollbar_kit.dart';
import '../../data/test_kit.dart';
import 'scan_test_kit.dart';

void main() {
  late AppDatabase db;
  late FakeLibraryService library;

  setUpAll(loadAppFonts);
  setUp(() {
    db = inMemoryDatabase();
    library = FakeLibraryService(
      songs: [
        songRecord(1),
        songRecord(2, folder: 'Music/Anime/Openings/'),
        for (var i = 0; i < 9; i++) songRecord(10 + i, folder: 'Music/Folder $i/'),
      ],
      isPermissionGranted: true,
    );
  });
  tearDown(() => db.close());

  Widget app(Widget page, {Brightness brightness = Brightness.light, double textScale = 1}) =>
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          libraryServiceProvider.overrideWithValue(library),
          // The real file is read from the asset bundle, which never finishes under the test clock.
          notMusicFolderHintsProvider.overrideWithValue(const AsyncData(NotMusicFolderHints.none)),
        ],
        child: themedApp(page, brightness: brightness, textScale: textScale),
      );

  /// Saves every folder as picked, as after onboarding. Run before the page opens.
  Future<void> saveAllFolders(WidgetTester tester) => tester.runAsync(() async {
    final folders = await library.listMusicFolders();
    await LibraryRepository(db, DateTime.now).setPickedFolders([
      for (final folder in folders)
        PickedFolder(path: folder.path, relativePath: folder.relativePath),
    ]);
  });

  /// Settings with a button that opens Music folders, so Back has somewhere to go.
  Widget settingsWithFolders() => app(
    Builder(
      builder: (context) => TextButton(
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const MusicFoldersPage())),
        child: const Text('Open Music folders'),
      ),
    ),
  );

  Future<void> openFoldersAndUntick(WidgetTester tester, String folder) async {
    usePhoneWindow(tester);
    await saveAllFolders(tester);
    await tester.pumpWidget(settingsWithFolders());
    await tester.tap(find.text('Open Music folders'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text(folder), 200);
    await tester.tap(find.text(folder));
    await tester.pumpAndSettle();
  }

  for (final variant in themeVariants) {
    testWidgets('Music folders page in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await saveAllFolders(tester);
      await tester.pumpWidget(
        app(const MusicFoldersPage(), brightness: variant.brightness, textScale: variant.textScale),
      );
      await tester.pumpAndSettle();
      expect(find.text('11'), findsOneWidget);
      expect(find.text('Folders · 11'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
    });

    testWidgets('onboarding folder step in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        app(
          MusicFolderPickerStep(
            header: const Text('Pick music folders'),
            continueLabel: 'Continue',
            onSaved: () {},
          ),
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Songs directly in Music'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
    });
  }

  testWidgets('with a single folder the page does not say "all"', (tester) async {
    library = FakeLibraryService(songs: [songRecord(1)], isPermissionGranted: true);
    await saveAllFolders(tester);
    await tester.pumpWidget(settingsWithFolders());
    await tester.tap(find.text('Open Music folders'));
    await tester.pumpAndSettle();
    expect(find.text('From 1 folder.'), findsOneWidget);
  });

  testWidgets('8 folders show until "Show all"; unticking one offers a rescan at the bottom', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await saveAllFolders(tester);
    await tester.pumpWidget(app(const MusicFoldersPage()));
    await tester.pumpAndSettle();
    expect(find.text('Rescan with these folders'), findsNothing);

    await tester.scrollUntilVisible(find.text('Show all 11 folders'), 200);
    await tester.pumpAndSettle();
    expect(find.text('Folder 8'), findsNothing);
    await tester.tap(find.text('Show all 11 folders'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Folder 8'), 200);
    // To the middle: at the edges the page's bars lie over it.
    await Scrollable.ensureVisible(tester.element(find.text('Folder 8')), alignment: 0.5);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Folder 8'));
    await tester.pumpAndSettle();
    expect(find.text('10 songs after a rescan with these folders.'), findsOneWidget);
    expect(find.text('Rescan with these folders'), findsOneWidget);

    await tester.tap(find.text('Rescan with these folders'));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.scrollUntilVisible(find.textContaining('Skipped:'), -200);
    expect(
      find.text(
        'Skipped: 1 folder with 1 song. Its songs stay out of the app, but are not deleted.',
      ),
      findsOneWidget,
    );
    expect(find.text('Tick all folders'), findsOneWidget);
    expect(find.text('Rescan with these folders'), findsNothing);
  });

  testWidgets('a double tap on "Show all" does not untick the folder that comes there', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await saveAllFolders(tester);
    await tester.pumpWidget(app(const MusicFoldersPage()));
    await tester.pumpAndSettle();
    final showAll = find.text('Show all 11 folders');
    await tester.scrollUntilVisible(showAll, 200);
    await Scrollable.ensureVisible(tester.element(showAll), alignment: 0.5);
    await tester.pumpAndSettle();
    await doubleTap(tester, showAll);
    await tester.pumpAndSettle();
    expect(showAll, findsNothing);
    expect(find.text('Rescan with these folders'), findsNothing);
  });

  testWidgets('ticking a box leaves every row where it was', (tester) async {
    usePhoneWindow(tester);
    await saveAllFolders(tester);
    await tester.pumpWidget(app(const MusicFoldersPage()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Folder 3'), 200);
    await tester.pumpAndSettle();
    final listBefore = tester.getRect(find.byType(CustomScrollView));
    expect(find.text('Rescan library'), findsOneWidget);
    final rowsBefore = {
      for (final name in ['Folder 3', 'Folder 4']) name: tester.getTopLeft(find.text(name)),
    };

    await tester.tap(find.text('Folder 3'));
    await tester.pumpAndSettle();

    for (final MapEntry(key: name, value: before) in rowsBefore.entries) {
      expect(tester.getTopLeft(find.text(name)), before, reason: name);
    }
    // The bar at the bottom was already there: it changes its words, it does not grow over rows.
    expect(tester.getRect(find.byType(CustomScrollView)), listBefore);
    expect(find.text('Rescan with these folders'), findsOneWidget);
  });

  testWidgets('Back with ticks not rescanned asks; Discard leaves them unsaved', (tester) async {
    await openFoldersAndUntick(tester, 'Folder 2');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Rescan with these folders?'), findsOneWidget);
    expect(
      find.text('10 songs after the rescan. Discard keeps your library as it is.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Open Music folders'), findsOneWidget);
    final saved = await tester.runAsync(() => db.songQueries.pickedMusicFolders());
    expect(saved, hasLength(11));
  });

  testWidgets('Back with ticks not rescanned: Rescan saves them and leaves', (tester) async {
    await openFoldersAndUntick(tester, 'Folder 2');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rescan'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();

    expect(find.text('Open Music folders'), findsOneWidget);
    final saved = await tester.runAsync(() => db.songQueries.pickedMusicFolders());
    expect(saved, hasLength(10));
  });

  testWidgets('Back with no changes leaves at once', (tester) async {
    usePhoneWindow(tester);
    await saveAllFolders(tester);
    await tester.pumpWidget(settingsWithFolders());
    await tester.tap(find.text('Open Music folders'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Rescan with these folders?'), findsNothing);
    expect(find.text('Open Music folders'), findsOneWidget);
  });

  testWidgets('the access-lost banner shows after a scan without access', (tester) async {
    library.isPermissionGranted = false;
    library.grantsPermissionOnRequest = false;
    late ProviderContainer container;
    await tester.pumpWidget(
      app(
        Consumer(
          builder: (context, ref, _) {
            container = ProviderScope.containerOf(context);
            return const MusicAccessLostBanner();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Music access was turned off'), findsNothing);

    await container.read(libraryScanProvider.notifier).scan();
    await tester.pumpAndSettle();
    expect(find.text('Music access was turned off'), findsOneWidget);

    await tester.tap(find.text('Turn it back on'));
    await tester.pumpAndSettle();
    expect(library.permissionRequestCount, 1);
  });

  testWidgets('the scrollbar goes to the last folder and stops above the button', (tester) async {
    usePhoneWindow(tester);
    library = FakeLibraryService(
      songs: [for (var i = 0; i < 80; i++) songRecord(10 + i, folder: 'Music/Folder ${100 + i}/')],
      isPermissionGranted: true,
    );
    await saveAllFolders(tester);
    await tester.pumpWidget(app(const MusicFoldersPage()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Show all 80 folders'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show all 80 folders'));
    await tester.pumpAndSettle();
    await tester.showThumb(find.byType(CustomScrollView));
    final finger = await tester.takeThumb();
    await tester.moveThumb(finger, 900);
    expect(find.text('Folder 179'), findsOneWidget);
    final buttonsTop = tester.getTopLeft(find.byType(PageBottomBar)).dy;
    expect(tester.thumb!.bottom, inInclusiveRange(buttonsTop - 8, buttonsTop));
    await finger.up();
    await tester.pumpAndSettle();
  });
}
