import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/selection/song_selection.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/widgets/soft_buttons.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/song_sort.dart';
import 'package:music_player/data/repositories/song_facts_repository.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/features/playlists/playlist_widgets.dart';
import 'package:music_player/features/playlists/playlists_actions.dart';
import 'package:music_player/features/playlists/shown_songs.dart';
import 'package:music_player/features/playlists/smart/smart_playlist_page.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import 'playlist_test_kit.dart';

/// Sort and Filter on a smart playlist's page. Its rule matches three of [madeUpSongs]: 0 Paper
/// Lanterns and 1 Glass River by Made-Up Band, and 4 Sunday Static.
void main() {
  late AppDatabase db;
  late List<int> ids;
  late int playlistId;
  late List<List<int>> played;

  setUpAll(loadAppFonts);

  const threeSongs = SmartRule(
    field: SmartField.artist,
    op: SmartOp.isAny,
    values: ['Made-Up Band', 'The Placeholders'],
  );
  const longestFirst = SongSortChoice(SongSortKey.length, SortDirection.descending);

  SmartPlaylistRepository repository() => SmartPlaylistRepository(
    db,
    systemClock,
    SongFactsRepository(db, const LabelTuning(), const SongTagTuning()),
    const PlayTuning(),
  );

  /// Lets the background work (isolates) and the database finish.
  Future<void> settleSmart(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> openPlaylist(WidgetTester tester, {SongSortChoice? savedSort}) async {
    usePhoneWindow(tester);
    played = [];
    await tester.runAsync(() async {
      (db, ids) = await seededDatabase();
      playlistId = await repository().create('Both bands', [threeSongs]);
      if (savedSort != null) await repository().saveSort(playlistId, savedSort);
    });
    await tester.pumpWidget(
      pageApp(
        db,
        SmartPlaylistPage(playlistId: playlistId),
        overrides: [
          libraryServiceProvider.overrideWithValue(FakeLibraryService()),
          aiEnabledProvider.overrideWithValue(true),
          isAnalysisRunningProvider.overrideWithValue(false),
          playlistsActionsProvider.overrideWithValue(
            PlaylistsActions(
              onPlaySongs: (songIds, {startIndex = 0, shuffle = false, listName, source, listId}) =>
                  played.add(songIds),
            ),
          ),
        ],
      ),
    );
    await settleSmart(tester);
  }

  List<String> rowTitles(WidgetTester tester) => [
    for (final row in tester.widgetList<PlaylistSongRow>(find.byType(PlaylistSongRow)))
      row.song.title,
  ];

  testWidgets('starts by title, has no My order, and saves a picked sort', (tester) async {
    await openPlaylist(tester);
    expect(rowTitles(tester), ['Glass River', 'Paper Lanterns', 'Sunday Static']);
    await tester.tap(find.byType(SoftSortButton));
    await settleSmart(tester);
    expect(find.text('My order'), findsNothing);
    await tester.tap(find.text('Length'));
    await tester.pump();
    await tester.tap(find.text('Longest first'));
    await tester.pump();
    await tester.tap(find.text('Done'));
    await settleSmart(tester);
    expect(rowTitles(tester), ['Sunday Static', 'Glass River', 'Paper Lanterns']);
    final saved = await tester.runAsync(() => repository().byId(playlistId));
    expect(saved!.sort, longestFirst);
    await closeDatabase(tester, db);
  });

  testWidgets('holding a song selects: there is no order to change', (tester) async {
    await openPlaylist(tester);
    await tester.longPress(find.text('Glass River'));
    await settleSmart(tester);
    final container = ProviderScope.containerOf(tester.element(find.byType(SmartPlaylistPage)));
    expect(container.read(songSelectionProvider).selectedIds, hasLength(1));
    expect(find.byIcon(AppIcons.dragIndicator), findsNothing);
    await closeDatabase(tester, db);
  });

  testWidgets('opens in its saved sort; a filter narrows the count and what plays', (tester) async {
    await openPlaylist(tester, savedSort: longestFirst);
    expect(rowTitles(tester), ['Sunday Static', 'Glass River', 'Paper Lanterns']);
    expect(find.text('3 songs · 9 min'), findsOneWidget);
    ProviderScope.containerOf(
      tester.element(find.byType(SmartPlaylistPage)),
    ).read(playlistFilterProvider((isSmart: true, id: playlistId)).notifier).setName('made-up');
    await settleSmart(tester);
    expect(find.text('2 of 3 songs · 6 min'), findsOneWidget);
    await tester.tap(find.text('Paper Lanterns'));
    expect(played.single, [ids[1], ids[0]]);
    final row = tester.widget<PlaylistSongRow>(find.byType(PlaylistSongRow).first);
    expect(row.onRemoveFromPlaylist, isNull);
    await closeDatabase(tester, db);
  });

  testWidgets('a saved My order (from another version) counts as by title', (tester) async {
    await openPlaylist(tester, savedSort: const SongSortChoice.myOrder());
    expect(find.text('Title · A to Z', findRichText: true), findsOneWidget);
    expect(rowTitles(tester), ['Glass River', 'Paper Lanterns', 'Sunday Static']);
    await closeDatabase(tester, db);
  });
}
