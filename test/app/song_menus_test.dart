import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/app/wiring/feature_actions.dart';
import 'package:music_player/app/wiring/player_wiring.dart' as wiring;
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/app_menu.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/favourites_repository.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/features/library/library_groups.dart';
import 'package:music_player/features/library/library_page.dart';
import 'package:music_player/features/library/song_list_page.dart';
import 'package:music_player/features/playlists/add_to_playlist_sheet.dart';
import 'package:music_player/features/playlists/favourites_page.dart';
import 'package:music_player/features/playlists/playlist_page.dart';
import 'package:music_player/features/search/search_lyrics_source.dart';
import 'package:music_player/features/search/search_page.dart';
import 'package:music_player/features/styles/label_page.dart';
import 'package:music_player/features/styles/styles_state.dart';
import 'package:music_player/features/styles/styles_tab.dart';
import 'package:music_player/features/tag_editor/tag_editor_page.dart';
import 'package:music_player/features/trim_song/trim_song_page.dart';
import 'package:music_player/platform/fake_song_trash_service.dart';
import 'package:music_player/platform/providers.dart';

import '../core/ui_test_kit.dart';
import '../data/test_kit.dart';
import '../features/player_bar/player_test_kit.dart';
import '../features/search/search_test_kit.dart';

/// The ⋮ of a song in the Library, on an album and an artist page, in Search, on a style page, in a
/// playlist and in Favourites, with the app's real wiring: which items it has, in which order, and
/// what each one opens.

const _kpop = LabelKey(LabelKind.style, 'Pop---K-pop');

/// Songs of the harness: one with an album and an artist, one with neither, and one whose album and
/// artist tags have spaces around them.
const _known = 0;
const _unknown = 2;
const _spaced = 1;

typedef _Item = (IconData, String);

const _Item _playNext = (AppIcons.playlistPlay, 'Play next');
const _Item _addToEnd = (AppIcons.queueMusic, 'Add to end of queue');
const _Item _addToPlaylist = (AppIcons.playlistAdd, 'Add to playlist…');
const _Item _goToAlbum = (AppIcons.album, 'Go to album');
const _Item _goToArtist = (AppIcons.person, 'Go to artist');
const _Item _goToArtistInPlaylists = (AppIcons.artist, 'Go to artist');
const _Item _editTags = (AppIcons.edit, 'Edit tags');
const _Item _trimSong = (AppIcons.contentCut, 'Trim song');
const _Item _songFile = (AppIcons.audioFile, 'Save as a song file…');
const _Item _notKpop = (AppIcons.block, 'Not K-pop');
const _Item _removeFromPlaylist = (AppIcons.removeCircleOutline, 'Remove from playlist');
const _Item _delete = (AppIcons.delete, 'Delete from phone');

const _queueItems = [_playNext, _addToEnd, _addToPlaylist];
const _fileItems = [_editTags, _trimSong, _songFile];

/// Every page with a song list, with the items of its menu for a song with and without an album and
/// an artist.
enum _Menu {
  library(
    known: [..._queueItems, _goToAlbum, _goToArtist, ..._fileItems, _delete],
    unknown: [..._queueItems, ..._fileItems, _delete],
  ),
  albumPage(
    known: [..._queueItems, _goToArtist, ..._fileItems, _delete],
    unknown: [..._queueItems, ..._fileItems, _delete],
  ),
  artistPage(
    known: [..._queueItems, _goToAlbum, ..._fileItems, _delete],
    unknown: [..._queueItems, ..._fileItems, _delete],
  ),
  search(
    known: [..._queueItems, _goToAlbum, _goToArtist, ..._fileItems, _delete],
    unknown: [..._queueItems, ..._fileItems, _delete],
  ),
  stylePage(
    known: [_notKpop, ..._queueItems, _goToAlbum, _goToArtist, ..._fileItems, _delete],
    unknown: [_notKpop, ..._queueItems, ..._fileItems, _delete],
  ),
  playlist(
    known: [
      ..._queueItems,
      _goToAlbum,
      _goToArtistInPlaylists,
      ..._fileItems,
      _removeFromPlaylist,
      _delete,
    ],
    unknown: [
      ..._queueItems,
      _goToAlbum,
      _goToArtistInPlaylists,
      ..._fileItems,
      _removeFromPlaylist,
      _delete,
    ],
  ),
  favourites(
    known: [..._queueItems, _goToAlbum, _goToArtistInPlaylists, ..._fileItems, _delete],
    unknown: [..._queueItems, _goToAlbum, _goToArtistInPlaylists, ..._fileItems, _delete],
  );

  const _Menu({required this.known, required this.unknown});

  final List<_Item> known;
  final List<_Item> unknown;
}

late PlayerHarness h;
late FakeSongTrashService trash;
late int playlistId;

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await tester.pump(const Duration(milliseconds: 250));
  }
}

Widget _pageOf(_Menu menu) {
  final songs = SongGroup(
    name: '',
    songIds: [
      for (final i in const [_known, _spaced, _unknown]) h.songIds[i],
    ],
  );
  return switch (menu) {
    _Menu.library => const LibraryPage(stylesTab: StylesTabSliver()),
    // Pages opened as an album and an artist the library does not have, so they keep these songs.
    _Menu.albumPage => SongListPage(title: 'Made up', group: songs, kind: SongListKind.album),
    _Menu.artistPage => SongListPage(title: 'Made up', group: songs, kind: SongListKind.artist),
    _Menu.search => const SearchPage(),
    _Menu.stylePage => const LabelPage(labelKey: _kpop),
    _Menu.playlist => PlaylistPage(playlistId: playlistId),
    _Menu.favourites => const FavouritesPage(),
  };
}

Future<void> _show(WidgetTester tester, _Menu menu, {int song = _known}) async {
  usePhoneWindow(tester);
  trash = FakeSongTrashService();
  h = (await tester.runAsync(() async {
    final harness = await PlayerHarness.start(
      songCount: 3,
      overrides: [
        ...wiring.playerOverrides(),
        ...featureActionOverrides(),
        songTrashServiceProvider.overrideWithValue(trash),
        searchOnTestThread,
        searchFactsOnTestThread,
        searchLyricsSourceProvider.overrideWithValue(const FixedSearchLyrics([])),
      ],
    );
    final db = harness.db;
    Future<void> setTags(int index, {required String album, required String artist}) =>
        (db.update(db.songs)..where((s) => s.id.equals(harness.songIds[index]))).write(
          SongsCompanion(album: Value(album), artist: Value(artist)),
        );
    await setTags(_unknown, album: '', artist: '<unknown>');
    await setTags(_spaced, album: ' Album 1 ', artist: ' Imaginary Duo ');
    final random = Random(1);
    for (final id in harness.songIds) {
      await seedAnalysis(db, id, embedding: axisEmbedding(0, random));
    }
    final playlists = PlaylistRepository(db, systemClock);
    playlistId = await playlists.create('Road trip');
    await playlists.addSongs(playlistId, harness.songIds);
    for (final id in harness.songIds) {
      await FavouritesRepository(db, systemClock).addFavourite(id);
    }
    return harness;
  }))!;
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(h.dispose);
    await tester.pump(const Duration(seconds: 1));
  });
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: h.container,
      child: themedApp(
        _pageOf(menu),
        navigatorKey: h.container.read(rootNavigatorKeyProvider),
        disableAnimations: true,
      ),
    ),
  );
  await _settle(tester);
  if (menu == _Menu.search) {
    await tester.enterText(find.byType(TextField), harnessTitles[song]);
    await _settle(tester);
  }
}

Future<void> _openMenu(WidgetTester tester, {int song = _known}) async {
  await tester.tap(find.byTooltip('More for ${harnessTitles[song]}').first);
  await _settle(tester);
}

Future<void> _pick(WidgetTester tester, String label, {int song = _known}) async {
  await _openMenu(tester, song: song);
  await tester.tap(find.widgetWithText(AppMenuChoice, label));
  await _settle(tester);
}

Future<void> _back(WidgetTester tester) async {
  h.container.read(rootNavigatorKeyProvider).currentState!.pop();
  await _settle(tester);
}

List<_Item> _openItems(WidgetTester tester) => [
  for (final choice in tester.widgetList<AppMenuChoice>(find.byType(AppMenuChoice)))
    (choice.item.icon, choice.item.label),
];

SongListPage _songList(WidgetTester tester) => tester.widget(find.byType(SongListPage).last);

void main() {
  setUpAll(loadAppFonts);

  for (final menu in _Menu.values) {
    testWidgets('${menu.name}: the items for a song with an album and an artist', (tester) async {
      await _show(tester, menu);
      await _openMenu(tester);
      expect(_openItems(tester), menu.known);
    });

    testWidgets('${menu.name}: the items for a song without them', (tester) async {
      await _show(tester, menu, song: _unknown);
      await _openMenu(tester, song: _unknown);
      expect(_openItems(tester), menu.unknown);
    });

    testWidgets('${menu.name}: each item does its work on that song', (tester) async {
      await _show(tester, menu);
      final songId = h.songIds[_known];
      final labels = {for (final (_, label) in menu.known) label};

      await tester.runAsync(() => h.controller.playSongs([h.songIds[_unknown]], listName: 'One'));
      await _settle(tester);
      await _pick(tester, 'Add to end of queue');
      expect(h.queue, [h.songIds[_unknown], songId]);
      await tester.runAsync(
        () => h.controller.playSongs([h.songIds[_unknown], h.songIds[_spaced]], listName: 'Two'),
      );
      await _settle(tester);
      await _pick(tester, 'Play next');
      expect(h.queue, [h.songIds[_unknown], songId, h.songIds[_spaced]]);

      await _pick(tester, 'Add to playlist…');
      final sheet = tester.widget<AddToPlaylistSheet>(find.byType(AddToPlaylistSheet));
      expect(sheet.songIds, [songId]);
      expect(sheet.songTitles, [harnessTitles[_known]]);
      await _back(tester);

      if (labels.contains('Go to album')) {
        await _pick(tester, 'Go to album');
        expect((_songList(tester).kind, _songList(tester).title), (SongListKind.album, 'Album 0'));
        await _back(tester);
      }
      if (labels.contains('Go to artist')) {
        await _pick(tester, 'Go to artist');
        expect(
          (_songList(tester).kind, _songList(tester).title),
          (SongListKind.artist, harnessArtists[_known]),
        );
        await _back(tester);
      }

      await _pick(tester, 'Edit tags');
      final editor = tester.widget<TagEditorPage>(find.byType(TagEditorPage));
      expect(editor.request.songIds, [songId]);
      expect(editor.request.listName, isNull);
      await _back(tester);

      await _pick(tester, 'Trim song');
      expect(tester.widget<TrimSongPage>(find.byType(TrimSongPage)).songId, songId);
      await _back(tester);

      await _pick(tester, 'Delete from phone');
      final (deletedMediaStoreIds, isToTrash) = trash.calls.single;
      expect(deletedMediaStoreIds, [_known + 1]);
      expect(isToTrash, isTrue);
    });
  }

  for (final (menu, opensIt) in [
    (_Menu.library, true),
    (_Menu.search, true),
    (_Menu.stylePage, true),
    // The playlists look for the tag as it is written.
    (_Menu.playlist, false),
  ]) {
    testWidgets('${menu.name}: Go to album and artist for tags with spaces around them', (
      tester,
    ) async {
      await _show(tester, menu, song: _spaced);
      for (final (label, name) in [('Go to album', 'Album 1'), ('Go to artist', 'Imaginary Duo')]) {
        await _pick(tester, label, song: _spaced);
        expect(find.byType(SongListPage), opensIt ? findsOneWidget : findsNothing);
        if (!opensIt) continue;
        expect(_songList(tester).title, name);
        await _back(tester);
      }
    });
  }

  testWidgets('a playlist: Go to album of a song without one opens nothing', (tester) async {
    await _show(tester, _Menu.playlist);
    for (final label in ['Go to album', 'Go to artist']) {
      await _pick(tester, label, song: _unknown);
      expect(find.byType(SongListPage), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('style page: Not K-pop takes the song out, with an Undo', (tester) async {
    await _show(tester, _Menu.stylePage);
    await _pick(tester, 'Not K-pop');
    expect(find.byTooltip('More for ${harnessTitles[_known]}'), findsNothing);
    expect(find.text('Undo'), findsOneWidget);
  });

  testWidgets('a playlist: Remove from playlist takes the song out', (tester) async {
    await _show(tester, _Menu.playlist);
    await _pick(tester, 'Remove from playlist');
    expect(find.byTooltip('More for ${harnessTitles[_known]}'), findsNothing);
    expect(trash.calls, isEmpty);
  });

  group('the song leaves the list while its menu is open', () {
    Future<void> pickAfterItLeft(WidgetTester tester, _Menu menu, String label) async {
      await _show(tester, menu);
      await _openMenu(tester);
      final songId = h.songIds[_known];
      await tester.runAsync(
        () => switch (menu) {
          _Menu.stylePage =>
            h.container
                .read(labelsRepositoryProvider)
                .addFix(
                  UserLabelFix(
                    songId: songId,
                    field: LabelField.style,
                    action: LabelFixAction.remove,
                    value: _kpop.label,
                  ),
                ),
          _ => (h.db.delete(h.db.playlistSongs)..where((row) => row.songId.equals(songId))).go(),
        },
      );
      await _settle(tester);
      expect(find.byTooltip('More for ${harnessTitles[_known]}'), findsNothing);
      await tester.tap(find.widgetWithText(AppMenuChoice, label));
      await _settle(tester);
    }

    for (final label in ['Add to playlist…', 'Go to album', 'Edit tags', 'Trim song']) {
      testWidgets('style page: $label does nothing', (tester) async {
        await pickAfterItLeft(tester, _Menu.stylePage, label);
        expect(find.byType(LabelPage), findsOneWidget);
        expect(find.byType(AddToPlaylistSheet), findsNothing);
      });
    }

    testWidgets('style page: Delete from phone does nothing', (tester) async {
      await pickAfterItLeft(tester, _Menu.stylePage, 'Delete from phone');
      expect(trash.calls, isEmpty);
    });

    testWidgets('a playlist: Delete from phone still deletes it', (tester) async {
      await pickAfterItLeft(tester, _Menu.playlist, 'Delete from phone');
      expect(trash.calls, hasLength(1));
    });
  });
}
