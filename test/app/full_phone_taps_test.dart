import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/selection/selection_actions.dart';
import 'package:music_player/core/selection/song_selection.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/song_row.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/repositories/labels_repository.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/data/repositories/song_facts_repository.dart';
import 'package:music_player/data/settings/default_pins.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/features/library/library_page.dart';
import 'package:music_player/features/now_playing/now_playing_title.dart';
import 'package:music_player/features/now_playing/song_info_rating.dart';
import 'package:music_player/features/playlists/playlist_page.dart';
import 'package:music_player/features/playlists/remove_from_playlist.dart';
import 'package:music_player/features/playlists/smart/smart_builder_page.dart';
import 'package:music_player/features/styles/label_page.dart';
import 'package:music_player/features/styles/label_picker_sheet.dart';
import 'package:music_player/features/styles/styles_chips.dart';
import 'package:music_player/features/styles/styles_state.dart';
import 'package:music_player/features/styles/styles_tab.dart';
import 'package:music_player/features/tag_fixes/tag_fix_flow.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../core/ui_test_kit.dart';
import '../data/full_phone.dart';
import '../features/analysis_fakes.dart';
import '../features/playlists/playlist_test_kit.dart' hide settle;
import '../features/search/search_test_kit.dart';

/// Taps on a full phone, one of each kind: the app says so, and shows what is really saved.
void main() {
  const kpop = LabelKey(LabelKind.style, 'Pop---K-pop');
  final notSaved = find.text('Couldn’t save. Nothing was changed.');
  late FullPhone phone;
  late AppDatabase db;
  late List<int> songIds;

  setUpAll(loadAppFonts);
  setUp(() {
    phone = FullPhone();
    db = phone.database;
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  /// [page] over the made-up songs and their tags, after [prepare].
  Future<void> show(
    WidgetTester tester,
    Widget Function() page, {
    Future<void> Function()? prepare,
  }) async {
    usePhoneWindow(tester);
    await tester.runAsync(() async {
      (_, songIds) = await seededDatabase(db);
      await seedLabels(db, songIds);
      await prepare?.call();
    });
    addTearDown(() => closeDatabase(tester, db));
    await tester.pumpWidget(
      pageApp(
        db,
        page(),
        overrides: [
          ...FakeAnalysis().overrides,
          aiEnabledProvider.overrideWithValue(true),
          libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
          playerServiceProvider.overrideWithValue(FakePlayerService()),
          sharedSettingsStoreProvider.overrideWithValue(
            InMemorySettingsStore({DefaultPinsSeeder.isSeededKey: true}),
          ),
        ],
      ),
    );
    await settle(tester);
  }

  /// A button "Go" that runs [onTap], for what opens from another page.
  Widget button(void Function(BuildContext context, WidgetRef ref) onTap) => Consumer(
    builder: (context, ref, _) =>
        TextButton(onPressed: () => onTap(context, ref), child: const Text('Go')),
  );

  /// Taps [target] while the phone is full. [notSaved] must be in front of everything.
  Future<void> tapWhenFull(WidgetTester tester, Finder target) async {
    phone.isFull = true;
    await tester.tap(target);
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(notSaved.hitTestable(), findsOneWidget);
    expect(find.text('Undo'), findsNothing);
  }

  testWidgets('Delete in the smart playlist builder: the page stays open', (tester) async {
    late int id;
    await show(
      tester,
      () => button(
        (context, _) => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => SmartBuilderPage(playlistId: id))),
      ),
      prepare: () async => id =
          await SmartPlaylistRepository(
            db,
            systemClock,
            SongFactsRepository(db, const LabelTuning(), const SongTagTuning()),
            const PlayTuning(),
          ).create('Evenings', [
            const SmartRule(field: SmartField.artist, op: SmartOp.isAny, values: ['Made-Up Band']),
          ]),
    );
    await tester.tap(find.text('Go'));
    await settle(tester);
    await tapWhenFull(tester, find.text('Delete'));
    expect(find.byType(SmartBuilderPage), findsOneWidget);
  });

  testWidgets('a song out of a playlist: it stays in the list', (tester) async {
    late int id;
    await show(
      tester,
      () => PlaylistPage(playlistId: id),
      prepare: () async =>
          id = await PlaylistRepository(db, systemClock).createWithSongs('Road trip', songIds),
    );
    final row = find.ancestor(of: find.text(madeUpSongs[1].title), matching: find.byType(SongRow));
    await tester.tap(find.descendant(of: row, matching: find.byIcon(AppIcons.moreVert)));
    await settle(tester);
    await tapWhenFull(tester, find.text('Remove from playlist'));
    for (final song in madeUpSongs) {
      expect(find.text(song.title), findsOneWidget);
    }
  });

  testWidgets('ticked songs out of a playlist', (tester) async {
    late int id;
    await show(
      tester,
      () => button((context, ref) {
        final selection = ref.read(songSelectionProvider.notifier);
        selection.start(playlistListKey(id), songIds);
        selection.selectAll();
        ref.read(selectionActionsProvider).removeFromPlaylist(context);
      }),
      prepare: () async =>
          id = await PlaylistRepository(db, systemClock).createWithSongs('Road trip', songIds),
    );
    await tapWhenFull(tester, find.text('Go'));
  });

  testWidgets('a style page: Pin stays Pin, and Hide leaves the page open', (tester) async {
    await show(tester, () => const LabelPage(labelKey: kpop));
    await tapWhenFull(tester, find.text('Pin'));
    expect(find.text('Pin'), findsOneWidget);
    ScaffoldMessenger.of(tester.element(find.text('Pin'))).removeCurrentSnackBar();
    await settle(tester);
    expect(notSaved, findsNothing);

    await tester.tap(find.byTooltip('More options'));
    await settle(tester);
    await tapWhenFull(tester, find.text('Hide this label'));
    expect(find.byType(LabelPage), findsOneWidget);
  });

  testWidgets('a pin in Pick labels: the message is over the open sheet', (tester) async {
    await show(tester, () => button((context, _) => showLabelPickerSheet(context)));
    await tester.tap(find.text('Go'));
    await settle(tester);
    await tapWhenFull(
      tester,
      find.descendant(of: find.byType(LabelPickerSheet), matching: find.text('K-pop')),
    );
    expect(find.byType(LabelPickerSheet), findsOneWidget);
  });

  testWidgets('holding a language on the Styles tab: its chip comes back', (tester) async {
    await show(
      tester,
      () => const LibraryPage(stylesTab: StylesTabSliver(), initialTab: LibraryTab.styles),
    );
    final korean = find.ancestor(of: find.text('Korean'), matching: find.byType(LanguageHoldChip));
    await tester.scrollUntilVisible(
      find.text('Hold a language to hide it.'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    phone.isFull = true;
    final gesture = await tester.startGesture(tester.getCenter(korean));
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.up();
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(notSaved, findsOneWidget);
    expect(korean.hitTestable(), findsOneWidget);
  });

  testWidgets('the heart on Now playing stays empty', (tester) async {
    await show(tester, () => NowPlayingTitle(songId: songIds[0]));
    await tapWhenFull(tester, find.byTooltip('Add to Favourites'));
    expect(find.byTooltip('Add to Favourites'), findsOneWidget);
  });

  testWidgets('the stars in Song info stay empty', (tester) async {
    await show(tester, () => SongInfoRating(songId: songIds[0]));
    await tapWhenFull(tester, find.byTooltip('3 stars'));
    final stars = tester.widgetList<IconButton>(find.byType(IconButton));
    expect(stars.where((star) => star.isSelected ?? false), isEmpty);
  });

  testWidgets('Back to the AI’s guess: the user’s own answer stays', (tester) async {
    Future<List<LabelFix>> fixes() => db.labelQueries.allFixes();
    await show(
      tester,
      () => button(
        (context, _) => backToTagAiGuess(context, songId: songIds[0], field: LabelField.language),
      ),
      prepare: () => LabelsRepository(db, systemClock, const LabelTuning()).addFix(
        UserLabelFix(
          songId: songIds[0],
          field: LabelField.language,
          action: LabelFixAction.set,
          value: 'ja',
        ),
      ),
    );
    await tapWhenFull(tester, find.text('Go'));
    expect(await tester.runAsync(fixes), hasLength(1));
  });
}
