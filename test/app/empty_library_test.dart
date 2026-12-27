import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/scan_again.dart';
import 'package:music_player/data/database/app_database.dart' show AppDatabase;
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/library/library_page.dart';
import 'package:music_player/features/library_scan/library_scan_view_model.dart';
import 'package:music_player/features/library_scan/music_folder_choices.dart';
import 'package:music_player/features/styles/styles_tab.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/shared/song_lists/no_music.dart';

import '../core/ui_test_kit.dart';
import '../data/test_kit.dart';
import '../features/library_scan/scan_test_kit.dart';

/// Songs can appear on the phone, a scan can wait for [gate], and access can be lost.
class _PhoneLibrary extends ChangingLibraryService {
  _PhoneLibrary() : super(songs: const [], covers: const {});

  Completer<void>? gate;
  bool hasAccess = true;

  @override
  Future<List<MusicFolder>> listMusicFolders() async {
    await gate?.future;
    if (!hasAccess) throw const AudioPermissionDeniedException();
    return super.listMusicFolders();
  }
}

void main() {
  late AppDatabase db;
  late _PhoneLibrary phone;

  setUpAll(loadAppFonts);
  setUp(() {
    db = inMemoryDatabase();
    phone = _PhoneLibrary();
  });
  tearDown(() => db.close());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 25; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  Future<ProviderContainer> open(WidgetTester tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          libraryServiceProvider.overrideWithValue(phone),
          playerServiceProvider.overrideWithValue(FakePlayerService()),
          isMusicStillLoadingProvider.overrideWith(isMusicStillLoading),
          noMusicActionsProvider.overrideWithValue(
            NoMusicActions(chooseMusicFolder: (_) {}, scanAgain: scanAgainWithMessages),
          ),
        ],
        child: themedApp(const LibraryPage(stylesTab: StylesTabSliver())),
      ),
    );
    return ProviderScope.containerOf(tester.element(find.byType(LibraryPage)));
  }

  final noMusic = find.text('No music found on this phone');

  testWidgets('every tab of an empty library says the same, with the buttons', (tester) async {
    final container = await open(tester);
    await settle(tester);
    for (final tab in LibraryTab.values) {
      container.read(libraryTabRequestProvider.notifier).request(tab);
      await settle(tester);
      expect(noMusic, findsOneWidget, reason: tab.name);
      expect(find.text('Scan again'), findsOneWidget, reason: tab.name);
      expect(find.text('Choose music folder'), findsOneWidget, reason: tab.name);
      expect(find.textContaining('0 '), findsNothing, reason: tab.name);
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('not while the first scan runs, and it goes away when songs appear', (tester) async {
    phone.gate = Completer();
    final container = await open(tester);
    unawaited(container.read(libraryScanProvider.notifier).scan());
    await settle(tester);
    expect(noMusic, findsNothing);
    phone.gate!.complete();
    await settle(tester);
    expect(noMusic, findsOneWidget);

    // As setup saved it: a new folder is taken in.
    await tester.runAsync(
      () => container.read(musicFolderChoicesProvider).save(const [], const {}),
    );
    phone.songs = [songRecord(1)];
    await tester.tap(find.text('Scan again'));
    await settle(tester);
    expect(noMusic, findsNothing);
    expect(find.text('Made-up song 1'), findsOneWidget);
    expect(find.text('No songs found'), findsNothing);
    expect(find.text('1 new song added'), findsOneWidget);

    // Songs that were there already are not new.
    phone.songs = [songRecord(1), songRecord(2), songRecord(3)];
    final page = tester.element(find.byType(LibraryPage));
    unawaited(scanAgainWithMessages(page));
    await settle(tester);
    expect(find.text('2 new songs added'), findsOneWidget);
    unawaited(rescanFromSettings(page));
    await settle(tester);
    expect(find.text('No new songs found'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Scan again says that it scans, then that nothing was found', (tester) async {
    await open(tester);
    await settle(tester);
    phone.gate = Completer();
    await tester.tap(find.text('Scan again'));
    await settle(tester);
    expect(find.text('Checking your music folders…'), findsOneWidget);
    phone.gate!.complete();
    await settle(tester);
    expect(find.text('No songs found'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Scan again without music access says so', (tester) async {
    await open(tester);
    await settle(tester);
    phone.hasAccess = false;
    await tester.tap(find.text('Scan again'));
    await settle(tester);
    expect(find.text('Music access was turned off'), findsOneWidget);
    expect(find.text('Turn it back on'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
