import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/app/wiring/feature_actions.dart';
import 'package:music_player/core/delete/in_list_undo.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/widgets/song_row.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/features/library/song_list_page.dart';
import 'package:music_player/features/music_map/list/map_list_parts.dart';
import 'package:music_player/features/music_map/list/map_list_view.dart';
import 'package:music_player/platform/fake_song_trash_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/shared/song_lists/library_songs.dart';

import '../core/ui_test_kit.dart';
import '../features/player_bar/player_test_kit.dart';

final _l10n = AppLocalizationsEn();

void main() {
  setUpAll(loadAppFonts);

  late PlayerHarness h;

  Future<void> settle(WidgetTester tester) async {
    for (var step = 0; step < 6; step++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  /// The map's list over the real library, song menu and delete: songs 1 to 3 are ballads, 4 and 5
  /// jazz, 6 is piano.
  Future<void> start(WidgetTester tester) async {
    usePhoneWindow(tester, size: const Size(412, 1200));
    h = (await tester.runAsync(
      () => PlayerHarness.start(
        songCount: 6,
        overrides: [
          ...featureActionOverrides(),
          songTrashServiceProvider.overrideWithValue(FakeSongTrashService()),
        ],
      ),
    ))!;
    addTearDown(() => tester.runAsync(h.dispose));
    final ids = h.songIds;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: MaterialApp(
          navigatorKey: h.container.read(rootNavigatorKeyProvider),
          theme: buildAppTheme(AppThemeChoice.system, Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) {
                final present = ref.watch(librarySongsByIdProvider).value;
                if (present == null) return const SizedBox();
                List<int> only(List<int> songIds) => songIds.where(present.containsKey).toList();
                final kinds = {
                  MapKind('Latin'): only(ids.sublist(0, 3)),
                  MapKind('Jazz'): only(ids.sublist(3, 5)),
                  MapKind('Classical'): only(ids.sublist(5)),
                }..removeWhere((_, songIds) => songIds.isEmpty);
                return MapListView(
                  map: MusicMap(
                    songIdsByKind: kinds,
                    notYetSongIds: const [],
                    mixSongIds: const [],
                  ),
                  onPlayKind: (_, _) {},
                  onPlaySong: (_, _, _) {},
                  onSongMenu: (rowContext, song) => showLibrarySongMenu(rowContext, ref, song),
                );
              },
            ),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  Finder row(int songId) => find.byWidgetPredicate((w) => w is SongRow && w.songId == songId);
  Finder heading(String name) =>
      find.ancestor(of: find.text(name), matching: find.byType(MapListHeading));

  Future<void> deleteByMenu(WidgetTester tester, int songId) async {
    final title = tester.widget<SongRow>(row(songId)).title;
    await tester.tap(find.byTooltip(_l10n.songMoreFor(title)));
    await settle(tester);
    await tester.tap(find.text(_l10n.deleteFromPhone));
    await settle(tester);
  }

  testWidgets('the first song of a section: its Undo is under that section\'s heading', (
    tester,
  ) async {
    await start(tester);
    final first = h.songIds[3];
    await deleteByMenu(tester, first);
    expect(row(first), findsNothing);
    final strip = tester.getRect(find.byType(InListUndoStrip));
    expect(strip.top, tester.getRect(heading('Jazz')).bottom);
    expect(strip.bottom, tester.getRect(row(h.songIds[4])).top);
    expect(
      find.descendant(
        of: heading('Jazz'),
        matching: find.textContaining('1 song · All your songs of this kind'),
      ),
      findsOneWidget,
    );

    h.container.read(inListUndoProvider)!.onUndo();
    await settle(tester);
    expect(find.byType(InListUndoStrip), findsNothing);
    expect(tester.getRect(row(first)).top, tester.getRect(heading('Jazz')).bottom);
  });

  testWidgets('the only song of a section: the heading goes, its Undo stays there', (tester) async {
    await start(tester);
    final only = h.songIds[5];
    await deleteByMenu(tester, only);
    expect(heading('Classical'), findsNothing);
    expect(
      tester.getRect(find.byType(InListUndoStrip)).top,
      greaterThan(tester.getRect(row(h.songIds[4])).bottom),
    );

    h.container.read(inListUndoProvider)!.onUndo();
    await settle(tester);
    expect(tester.getRect(row(only)).top, tester.getRect(heading('Classical')).bottom);
  });
}
