import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/delete/delete_flow.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/app/wiring/feature_actions.dart';
import 'package:music_player/core/delete/delete_songs_seam.dart';
import 'package:music_player/core/delete/delete_undo_card.dart';
import 'package:music_player/core/delete/in_list_undo.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/selection/selectable_song_list.dart';
import 'package:music_player/core/selection/song_selection.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/theme/app_motion.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/core/widgets/song_row.dart';
import 'package:music_player/core/widgets/tab_page_scaffold.dart';
import 'package:music_player/data/settings/delete_without_asking_store.dart';
import 'package:music_player/features/library/library_groups.dart';
import 'package:music_player/features/library/song_list_page.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_song_trash_service.dart';
import 'package:music_player/platform/library_service.dart';
import 'package:music_player/platform/pigeon_system_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/song_trash_service.dart';

import '../core/ui_test_kit.dart';
import '../features/player_bar/player_test_kit.dart';

/// Acts like Android while another system prompt is open.
class _BusyTrash extends FakeSongTrashService {
  @override
  Future<Never> moveToTrash(List<int> mediaStoreIds) async =>
      throw PlatformException(code: PigeonSystemService.pickerBusyCode);
}

final Uint8List _picture = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

/// Every song has a cover, as long as its file is there. [isStuck]: no cover ever comes.
class _LibraryWithCovers extends FakeLibraryService {
  _LibraryWithCovers(this._trash, {this.isStuck = false}) : super(isPermissionGranted: true);
  final FakeSongTrashService _trash;
  final bool isStuck;

  @override
  Future<Uint8List?> loadArtwork(int mediaStoreId, int sizePx) {
    if (isStuck) return Completer<Uint8List?>().future;
    return Future.value(_trash.trashed.contains(mediaStoreId) ? null : _picture);
  }
}

void main() {
  setUpAll(loadAppFonts);

  const listKey = 'library';
  late PlayerHarness h;
  late FakeSongTrashService trash;
  late List<String> said;

  /// The app with its root navigator and the real Delete wiring; the home page shows [songIds]
  /// as a selectable list, below [spaceAbove] of empty list. With [isTabPage] it is a page as the
  /// Library's Songs tab, with the bar and the tabs over the list.
  Future<void> start(
    WidgetTester tester, {
    FakeSongTrashService? trashService,
    double spaceAbove = 0,
    bool isTabPage = false,
    LibraryService? library,
  }) async {
    usePhoneWindow(tester);
    trash = trashService ?? FakeSongTrashService();
    said = [];
    h = (await tester.runAsync(
      () => PlayerHarness.start(
        songCount: 5,
        library: library,
        overrides: [
          ...featureActionOverrides(),
          songTrashServiceProvider.overrideWithValue(trash),
          screenReaderAnnounceProvider.overrideWithValue((context, message) => said.add(message)),
        ],
      ),
    ))!;
    addTearDown(() => tester.runAsync(h.dispose));
    final rows = [
      SizedBox(height: spaceAbove),
      for (final (i, id) in h.songIds.indexed)
        SongRow(
          songId: id,
          title: harnessTitles[i],
          artist: harnessArtists.first,
          duration: const Duration(minutes: 3),
          cover: CoverArt(seedKey: '$id', title: harnessTitles[i]),
        ),
      SizedBox(height: phoneSize.height),
    ];
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: MaterialApp(
          navigatorKey: h.container.read(rootNavigatorKeyProvider),
          theme: buildAppTheme(AppThemeChoice.system, Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SelectableSongList(
              listKey: listKey,
              songIds: h.songIds,
              child: isTabPage
                  ? TabPageScaffold(
                      title: 'Library',
                      hasAppButtons: false,
                      header: const SizedBox(height: 48),
                      slivers: [SliverList.list(children: rows)],
                    )
                  : ListView(physics: const ClampingScrollPhysics(), children: rows),
            ),
          ),
        ),
      ),
    );
  }

  SongListPlace place() => SongListPlace(listKey, h.songIds);

  /// Starts [action] (a tap, a delete) in the test's own time, then lets the database work
  /// finish in real time while the UI catches up (snackbars come in).
  Future<void> settle(WidgetTester tester, [void Function()? action]) async {
    action?.call();
    for (var step = 0; step < 5; step++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> delete(WidgetTester tester, List<int> songIds, {SongListPlace? place}) {
    final context = h.container.read(rootNavigatorKeyProvider).currentContext!;
    return settle(
      tester,
      () => h.container.read(deleteSongsProvider)(context, songIds, place: place),
    );
  }

  testWidgets('the card shows the cover of a song that no page has shown before', (tester) async {
    final files = FakeSongTrashService();
    await start(tester, trashService: files, library: _LibraryWithCovers(files));
    await delete(tester, [h.songIds.first]);

    expect(files.trashed, hasLength(1));
    final card = tester.widgetList<SongCover>(
      find.descendant(of: find.byType(SnackBar), matching: find.byType(SongCover)),
    );
    expect(card.single.art.artworkBytes, _picture);
  });

  testWidgets('a cover that never comes does not hold up the delete', (tester) async {
    final files = FakeSongTrashService();
    await start(tester, trashService: files, library: _LibraryWithCovers(files, isStuck: true));
    await delete(tester, [h.songIds.first]);

    expect(files.trashed, hasLength(1));
  });

  testWidgets('one song whose row is on screen: the In-list strip, not a card; its Undo '
      'restores and only tells TalkBack', (tester) async {
    await start(tester);
    final song = h.songIds[1];
    h.container.read(songSelectionProvider.notifier).longPress(listKey, h.songIds, song);

    await delete(tester, [song], place: place());

    expect(h.container.read(songSelectionProvider).isActive, isFalse, reason: 'selection ends');
    final strip = h.container.read(inListUndoProvider)!;
    expect((strip.listKey, strip.songId, strip.title), (listKey, song, 'Blue Static'));
    expect(strip.songIdsBefore, h.songIds);
    expect(find.byType(DeleteUndoSlimCard), findsNothing);
    expect(find.byType(DeleteUndoTimerCard), findsNothing);
    expect(said, ['“Blue Static” moved to the phone’s trash. Undo button available.']);
    expect(trash.trashed, hasLength(1));

    await settle(tester, strip.onUndo);

    expect(trash.trashed, isEmpty);
    expect(said.last, 'Restored “Blue Static”');
    expect(find.byType(SnackBar), findsNothing, reason: 'the row simply comes back');
  });

  group('on a folder page', () {
    const folder = 'Test Folder';
    const folderKey = ('folder', folder);
    // Review R1-B04 saw the second strip go after about 3 s on a phone; not reproduced here.
    testWidgets('a second delete replaces the first strip, and its own strip stays 5 s', (
      tester,
    ) async {
      await start(tester);
      final ids = h.songIds;
      // The harness's own list, swapped for a real folder page.
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: h.container,
          child: MaterialApp(
            navigatorKey: h.container.read(rootNavigatorKeyProvider),
            theme: buildAppTheme(AppThemeChoice.system, Brightness.light),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SongListPage(
              title: folder,
              group: SongGroup(name: folder, songIds: ids),
              kind: SongListKind.folder,
            ),
          ),
        ),
      );
      await settle(tester);

      await delete(tester, [ids[1]], place: SongListPlace(folderKey, ids));
      await settle(tester);
      expect(find.byType(InListUndoStrip), findsOneWidget);

      final left = [
        for (final id in ids)
          if (id != ids[1]) id,
      ];
      await delete(tester, [ids[3]], place: SongListPlace(folderKey, left));
      await settle(tester);
      expect(find.byType(InListUndoStrip), findsOneWidget);
      expect(h.container.read(inListUndoProvider)!.songId, ids[3]);

      final time = h.container.read(inListUndoProvider)!.time;
      expect(time.used, lessThan(0.7), reason: 'its own 5 s, not what the first had left');
      await tester.pump(AppMotion.deleteUndoCard * (0.95 - time.used));
      expect(find.byType(InListUndoStrip), findsOneWidget, reason: 'its own 5 s are not up');
      await tester.pump(AppMotion.deleteUndoCard * 0.1);
      await tester.pump();
      expect(find.byType(InListUndoStrip), findsNothing);
    });
  });

  testWidgets('the last song of a list: the Slim card, since the empty list has no place for '
      'the strip (review R1-B03)', (tester) async {
    await start(tester);
    final song = h.songIds[2];

    await delete(tester, [song], place: SongListPlace(listKey, [song]));

    expect(h.container.read(inListUndoProvider), isNull);
    expect(find.byType(DeleteUndoSlimCard), findsOneWidget);
  });

  testWidgets('one song from outside a list (the queue): the Slim card; its Undo restores '
      'with a "Restored" snackbar', (tester) async {
    await start(tester);

    await delete(tester, [h.songIds[0]]);

    expect(h.container.read(inListUndoProvider), isNull);
    expect(find.byType(DeleteUndoSlimCard), findsOneWidget);
    expect(find.textContaining('Deleted “Paper Lanterns”', findRichText: true), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await settle(tester);

    expect(trash.trashed, isEmpty);
    expect(find.byType(DeleteUndoSlimCard), findsNothing);
    expect(find.text('Restored “Paper Lanterns”'), findsOneWidget);
  });

  testWidgets('one song whose row is scrolled out of sight: the Slim card', (tester) async {
    await start(tester, spaceAbove: phoneSize.height * 2);

    await delete(tester, [h.songIds[0]], place: place());

    expect(h.container.read(inListUndoProvider), isNull);
    expect(find.byType(DeleteUndoSlimCard), findsOneWidget);
  });

  group('under a bar that floats over the list (the Library tabs)', () {
    Future<void> deleteScrolledBy(WidgetTester tester, double offset) async {
      await start(tester, isTabPage: true);
      Scrollable.of(tester.element(find.text(harnessTitles[1]))).position.jumpTo(offset);
      await tester.pump();
      await delete(tester, [h.songIds[0]], place: place());
    }

    testWidgets('a row half under it: the Slim card, the strip would be half hidden', (
      tester,
    ) async {
      await deleteScrolledBy(tester, 36);

      expect(h.container.read(inListUndoProvider), isNull);
      expect(find.byType(DeleteUndoSlimCard), findsOneWidget);
    });

    testWidgets('a whole row: the strip', (tester) async {
      await deleteScrolledBy(tester, 0);

      expect(h.container.read(inListUndoProvider), isNotNull);
      expect(find.byType(DeleteUndoSlimCard), findsNothing);
    });
  });

  testWidgets('several songs: the Card + timer with "3 songs"; it closes when the time is up', (
    tester,
  ) async {
    await start(tester);

    await delete(tester, h.songIds.sublist(0, 3), place: place());

    expect(find.byType(DeleteUndoTimerCard), findsOneWidget);
    expect(find.text('3 songs'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(DeleteUndoTimerCard), matching: find.byType(SongCover)),
      findsNWidgets(3),
      reason: 'the deleted songs\' covers fan out on the left',
    );
    expect(said, ['3 songs moved to the phone’s trash. Undo button available.']);

    await tester.pump(const Duration(seconds: 8));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(DeleteUndoTimerCard), findsNothing);
    expect(trash.trashed, hasLength(3), reason: 'the songs stay deleted');
  });

  testWidgets('swiping the card away closes it and tells TalkBack the songs stay in the trash', (
    tester,
  ) async {
    await start(tester);
    await delete(tester, h.songIds.sublist(0, 2));

    await tester.drag(find.byType(DeleteUndoTimerCard), const Offset(400, 0));
    await settle(tester);

    expect(find.byType(DeleteUndoTimerCard), findsNothing);
    expect(said.last, 'Undo closed. The songs stay in the phone’s trash.');
    expect(trash.trashed, hasLength(2));
  });

  testWidgets('Android 10: says it needs Android 11 and deletes nothing', (tester) async {
    await start(tester, trashService: FakeSongTrashService(isSupported: false));

    await delete(tester, [h.songIds[0]]);

    expect(find.text('Deleting songs needs Android 11 or newer.'), findsOneWidget);
    expect(find.byType(DeleteUndoSlimCard), findsNothing);
  });

  testWidgets('the user says no to Android\'s prompt: nothing shows', (tester) async {
    await start(tester);
    trash.allowPrompt = false;

    await delete(tester, [h.songIds[0]], place: place());

    expect(find.byType(SnackBar), findsNothing);
    expect(h.container.read(inListUndoProvider), isNull);
    expect(said, isEmpty);
  });

  testWidgets('another Android prompt is open: nothing shows and nothing throws', (tester) async {
    await start(tester, trashService: _BusyTrash());

    await delete(tester, [h.songIds[0]]);

    expect(tester.takeException(), isNull);
    expect(find.byType(SnackBar), findsNothing);
    expect(said, isEmpty);
  });

  group('Android does not ask (Media management is on)', () {
    Future<void> startAllowed(WidgetTester tester, {required bool isOn}) async {
      await start(tester);
      trash.access = MediaManagementAccess.on;
      await tester.runAsync(
        () => h.container.read(deleteWithoutAskingStoreProvider).save(isOn: isOn),
      );
    }

    testWidgets('Delete without asking on: deletes at once', (tester) async {
      await startAllowed(tester, isOn: true);
      await delete(tester, [h.songIds[0]]);
      expect(trash.trashed, hasLength(1));
    });

    testWidgets('off: Suzu asks; Cancel deletes nothing, Delete deletes', (tester) async {
      await startAllowed(tester, isOn: false);

      await delete(tester, [h.songIds[0]]);
      expect(find.text('Delete “Paper Lanterns”?'), findsOneWidget);
      expect(find.text('It goes to the phone’s trash. You can undo it.'), findsOneWidget);
      expect(trash.calls, isEmpty);
      await settle(tester, () => tester.tap(find.text('Cancel')));
      expect(trash.calls, isEmpty);
      expect(find.byType(DeleteUndoSlimCard), findsNothing);

      await delete(tester, [h.songIds[0]]);
      await settle(tester, () => tester.tap(find.text('Delete')));
      expect(trash.trashed, hasLength(1));
      expect(find.byType(DeleteUndoSlimCard), findsOneWidget);

      await settle(tester, () => tester.tap(find.text('Undo')));
      expect(trash.trashed, isEmpty, reason: 'Undo does not ask');
    });

    testWidgets('off: one question for several songs', (tester) async {
      await startAllowed(tester, isOn: false);
      await delete(tester, h.songIds.sublist(0, 3), place: place());
      expect(find.text('Delete 3 songs?'), findsOneWidget);
      expect(find.text('They go to the phone’s trash. You can undo it.'), findsOneWidget);
      await settle(tester, () => tester.tap(find.text('Delete')));
      expect(trash.trashed, hasLength(3));

      await settle(tester, () => tester.tap(find.text('Undo')));
      expect(trash.trashed, isEmpty);
    });
  });

  testWidgets('off without the access: only Android asks', (tester) async {
    await start(tester);
    await tester.runAsync(
      () => h.container.read(deleteWithoutAskingStoreProvider).save(isOn: false),
    );
    await delete(tester, [h.songIds[0]]);
    expect(find.text('Cancel'), findsNothing);
    expect(trash.trashed, hasLength(1));
  });
}
