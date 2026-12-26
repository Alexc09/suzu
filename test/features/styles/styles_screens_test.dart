import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart' show AsyncCallback;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/delete/delete_undo_card.dart';
import 'package:music_player/core/selection/song_selection.dart';
import 'package:music_player/core/song_file/song_file_menu.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/repositories/labels_repository.dart';
import 'package:music_player/data/settings/default_pins.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/library/library_page.dart';
import 'package:music_player/features/styles/label_page.dart';
import 'package:music_player/features/styles/label_picker_sheet.dart';
import 'package:music_player/features/styles/label_row.dart';
import 'package:music_player/features/styles/styles_providers.dart';
import 'package:music_player/features/styles/styles_state.dart';
import 'package:music_player/features/styles/styles_tab.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/shared/song_menu/song_actions.dart';

import '../../core/double_tap.dart';
import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import '../analysis_fakes.dart';
import '../delete_test_kit.dart';

/// Widget tests for Library › Styles, the label picker and a label page.
///
/// While analysis runs, the Styles tab's analysis bar moves, so
/// `pumpAndSettle` would never return: these tests draw frames with
/// [settle] instead. The bar stops under "Remove animations".
/// Hiding a label takes a moment, as in a busy database.
class _SlowHide implements StylesActions {
  @override
  Future<AsyncCallback> hide(LabelKey key) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    return () async {};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late AppDatabase db;
  late FakeAnalysis analysis;
  late List<int> seededIds;
  const kpop = LabelKey(LabelKind.style, 'Pop---K-pop');

  setUpAll(loadAppFonts);
  setUp(() {
    db = inMemoryDatabase();
    // Three of the four seeded songs are analysed, and the phone analyses the last one.
    analysis = FakeAnalysis(runningProgress(3, 4));
  });
  tearDown(() => db.close());

  /// Four made-up songs; three analysed, so analysis is "partway".
  Future<void> seed() async {
    final ids = seededIds = await seedSongs(db, [
      scannedSong(1, title: 'Paper Lanterns', artist: 'Made-up Band'),
      scannedSong(2, title: 'Blue Static', artist: 'Made-up Band'),
      scannedSong(3, title: 'Quiet Harbour', artist: ''),
      scannedSong(4, title: 'Not Yet Heard'),
    ]);
    final random = Random(1);
    await seedAnalysis(db, ids[0], embedding: axisEmbedding(0, random), languageCode: 'ja');
    await seedAnalysis(db, ids[1], embedding: axisEmbedding(0, random), languageCode: 'ja');
    await seedAnalysis(
      db,
      ids[2],
      embedding: axisEmbedding(1, random),
      styles: const [('Electronic---Ambient', 0.5)],
      hasVocals: false,
      languageCode: null,
    );
  }

  Widget app(
    Widget page, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
    bool disableAnimations = false,
    List<Override> overrides = const [],
  }) => ProviderScope(
    overrides: [
      ...overrides,
      ...analysis.overrides,
      databaseProvider.overrideWithValue(db),
      libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
      playerServiceProvider.overrideWithValue(FakePlayerService()),
      // The default pins were set on an earlier day, so these tests start
      // with nothing pinned (styles_actions_test covers the default pins).
      sharedSettingsStoreProvider.overrideWithValue(
        InMemorySettingsStore({DefaultPinsSeeder.isSeededKey: true}),
      ),
    ],
    child: themedApp(
      page,
      brightness: brightness,
      textScale: textScale,
      disableAnimations: disableAnimations,
    ),
  );

  const stylesTab = LibraryPage(stylesTab: StylesTabSliver(), initialTab: LibraryTab.styles);

  /// Lets drift queries and the background isolate finish, then draws frames.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> show(WidgetTester tester, Widget widget) async {
    usePhoneWindow(tester);
    await tester.runAsync(seed);
    await tester.pumpWidget(widget);
    await settle(tester);
  }

  for (final variant in themeVariants) {
    testWidgets('Styles tab: analysis card, pinned, more styles, languages (${variant.name})', (
      tester,
    ) async {
      await show(
        tester,
        app(stylesTab, brightness: variant.brightness, textScale: variant.textScale),
      );
      expect(find.text('3 of 4 songs analysed'), findsOneWidget);
      expect(find.text('Pick labels'), findsOneWidget);
      expect(
        find.text('Nothing pinned. Tap Pick labels to choose the styles you care about.'),
        findsOneWidget,
      );
      expect(find.text('K-pop'), findsOneWidget);
      expect(find.text('2 songs so far'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
    });

    testWidgets('label picker: search and pin (${variant.name})', (tester) async {
      await show(
        tester,
        app(stylesTab, brightness: variant.brightness, textScale: variant.textScale),
      );
      await tester.tap(find.text('Pick labels'));
      await settle(tester);
      expect(
        find.descendant(of: find.byType(LabelPickerSheet), matching: find.text('Most songs')),
        findsOneWidget,
      );
      await expectAccessibleTapTargets(tester);

      await tester.enterText(
        find.descendant(of: find.byType(LabelPickerSheet), matching: find.byType(TextField)),
        'K',
      );
      await tester.pump();
      expect(find.text('1 label'), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('K-pop')));
      await settle(tester);
      final pinned = await tester.runAsync(db.labelQueries.pinnedLabelsInOrder);
      expect([for (final p in pinned!) p.label], ['Pop---K-pop']);
    });

    testWidgets('label page: songs, Play, Pin and the honesty line (${variant.name})', (
      tester,
    ) async {
      await show(
        tester,
        app(
          const LabelPage(labelKey: kpop),
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      expect(find.text('Pop · 2 songs so far'), findsOneWidget);
      expect(find.text('Blue Static'), findsOneWidget);
      expect(find.text('Paper Lanterns'), findsOneWidget);
      expect(find.text('Play'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
    });
  }

  testWidgets('a pinned style stays where it was dropped, in every frame', (tester) async {
    await show(tester, app(stylesTab));
    final labels = ProviderScope.containerOf(
      tester.element(find.byType(StylesTabSliver)),
    ).read(labelsRepositoryProvider);
    const ambient = LabelKey(LabelKind.style, 'Electronic---Ambient');
    const japanese = LabelKey(LabelKind.language, 'ja');
    await tester.runAsync(() async {
      for (final label in const [kpop, ambient, japanese]) {
        await labels.pin(label.kind, label.label);
      }
    });
    await settle(tester);

    /// From top to bottom, also the one that glides to its place.
    List<LabelKey> pinned() {
      double topOf(Element row) => (row.renderObject! as RenderBox).localToGlobal(Offset.zero).dy;
      final rows =
          find
              .byWidgetPredicate((widget) => widget is LabelRow && widget.dragHandle != null)
              .evaluate()
              .toList()
            ..sort((a, b) => topOf(a).compareTo(topOf(b)));
      return [for (final row in rows) (row.widget as LabelRow).labelKey];
    }

    expect(pinned(), [kpop, ambient, japanese]);
    final handles = find.byIcon(AppIcons.dragIndicator);
    final rowHeight = tester.getCenter(handles.at(1)).dy - tester.getCenter(handles.at(0)).dy;
    final gesture = await tester.startGesture(tester.getCenter(handles.at(2)));
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(Offset(0, -2 * rowHeight / 10));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 300));
    await gesture.up();
    for (var frame = 0; frame < 60; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(pinned(), [japanese, kpop, ambient], reason: 'frame $frame');
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    }
    // Shown from what was saved again: a change made elsewhere shows.
    await tester.runAsync(() => labels.movePinned(0, 2));
    await settle(tester);
    expect(pinned(), [kpop, ambient, japanese]);
  });

  testWidgets('a style page: Pin, Shuffle, then Play at the end, 44 high; its ⋮ is at the top', (
    tester,
  ) async {
    await show(tester, app(const LabelPage(labelKey: kpop)));
    final pin = tester.getCenter(find.bySemanticsLabel('Pin'));
    final shuffle = tester.getCenter(find.bySemanticsLabel('Shuffle'));
    final play = find.widgetWithText(FilledButton, 'Play');
    expect(pin.dx, lessThan(shuffle.dx));
    expect(shuffle.dx, lessThan(tester.getCenter(play).dx));
    // The button itself; 48 can be tapped.
    expect(
      tester.getSize(find.descendant(of: play, matching: find.byType(Material)).first).height,
      44,
    );

    await tester.tap(find.byTooltip('More options'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Hide this label'), findsOneWidget);
  });

  testWidgets('Back while "Hide this label" still saves leaves the page below open', (
    tester,
  ) async {
    await show(
      tester,
      app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => openLabelPage(context, kpop),
            child: const Text('PAGE BELOW'),
          ),
        ),
        overrides: [stylesActionsProvider.overrideWithValue(_SlowHide())],
      ),
    );
    await tester.tap(find.text('PAGE BELOW'));
    await settle(tester);
    final navigator = Navigator.of(tester.element(find.byType(LabelPage)));
    await tester.tap(find.byTooltip('More options'));
    await settle(tester);
    await tester.tap(find.text('Hide this label'));
    await tester.pump();
    // The label is hidden while the page still slides away.
    navigator.pop();
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.byType(LabelPage), findsNothing);
    expect(find.text('PAGE BELOW'), findsOneWidget);
    expect(find.textContaining('hidden'), findsOneWidget);
  });

  testWidgets('label page: "Not K-pop" moves the song to "Removed by you" with Undo', (
    tester,
  ) async {
    await show(tester, app(const LabelPage(labelKey: kpop)));
    await tester.tap(find.byTooltip('More for Blue Static'));
    await settle(tester);
    await tester.tap(find.text('Not K-pop'));
    await settle(tester);
    expect(find.text('Removed from K-pop'), findsOneWidget);
    expect(find.text('You said: not K-pop'), findsOneWidget);
    expect(find.text('Put back'), findsOneWidget);
  });

  testWidgets('a double tap on "Put back" puts one song back', (tester) async {
    await show(tester, app(const LabelPage(labelKey: kpop)));
    final actions = ProviderScope.containerOf(
      tester.element(find.byType(LabelPage)),
    ).read(stylesActionsProvider);
    await tester.runAsync(() async {
      // A third K-pop song.
      await seedAnalysis(
        db,
        seededIds[3],
        embedding: axisEmbedding(0, Random(2)),
        languageCode: 'ko',
      );
      for (final id in [seededIds[1], seededIds[3]]) {
        await actions.removeSong(id, kpop);
      }
    });
    await settle(tester);
    expect(find.text('Put back'), findsNWidgets(2));
    // The song goes back into the list above, so the other removed song comes down to the finger.
    await doubleTap(tester, find.text('Put back').last);
    await settle(tester);
    expect(find.text('Put back'), findsOneWidget);
  });

  testWidgets('a double tap on "Show again" shows one hidden style again', (tester) async {
    await tester.runAsync(() async {
      for (final (field, label) in [
        (LabelField.style, kpop.label),
        (LabelField.style, 'Electronic---Ambient'),
        (LabelField.language, 'ja'),
      ]) {
        await LabelsRepository(db, DateTime.now, const LabelTuning()).addFix(
          UserLabelFix(songId: null, field: field, action: LabelFixAction.hide, value: label),
        );
      }
    });
    await show(tester, app(stylesTab));
    final again = find.text('Show again');
    await tester.scrollUntilVisible(again.first, 200, scrollable: find.byType(Scrollable).last);
    await settle(tester);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -400));
    await settle(tester);
    expect(again, findsNWidgets(3));
    // At the end of the page the row above comes down to the finger.
    await doubleTap(tester, again.last);
    await settle(tester);
    expect(again, findsNWidgets(2));
  });

  testWidgets('label page: a long-press starts selection and opens no menu', (tester) async {
    await show(tester, app(const LabelPage(labelKey: kpop)));
    await tester.longPress(find.text('Blue Static'));
    await settle(tester);
    expect(find.text('Not K-pop'), findsNothing);
    final selection = ProviderScope.containerOf(
      tester.element(find.byType(LabelPage)),
    ).read(songSelectionProvider);
    expect(selection.isActive, isTrue);
    expect(selection.listKey, ('label', kpop.kind, kpop.label));
  });

  testWidgets('label page: ⋮ › Delete from phone (last) passes the song and the page list', (
    tester,
  ) async {
    final deletes = DeleteRecorder();
    await show(tester, app(const LabelPage(labelKey: kpop), overrides: [deletes.override]));
    await tester.tap(find.byTooltip('More for Blue Static'));
    await settle(tester);
    expect(openMenuLabels().last, 'Delete from phone');
    await tester.tap(find.text('Delete from phone'));
    await settle(tester);
    // Songs 1 and 2 are K-pop, listed by title: Blue Static (2), Paper Lanterns (1).
    expect(deletes.calls, [
      '${[seededIds[1]]} place:(label, LabelKind.style, Pop---K-pop) ${[seededIds[1], seededIds[0]]}',
    ]);
  });

  testWidgets('label page: ⋮ has the Library menu\'s items, in its order, and runs them', (
    tester,
  ) async {
    final calls = <String>[];
    final actions = SongActions(
      playNext: (_) {},
      addToEndOfQueue: (_) {},
      addToPlaylist: (context, ids) => calls.add('add to playlist $ids'),
      openAlbum: (context, album) => calls.add('album $album'),
      openArtist: (context, artist) => calls.add('artist $artist'),
      editTags: (context, ids, {listName}) => calls.add('edit tags $ids'),
      trimSong: (context, id) => calls.add('trim $id'),
    );
    await show(
      tester,
      app(
        const LabelPage(labelKey: kpop),
        overrides: [
          songActionsProvider.overrideWithValue(actions),
          songFileMenuProvider.overrideWithValue((_, id) => calls.add('song file $id')),
        ],
      ),
    );
    await tester.tap(find.byTooltip('More for Paper Lanterns'));
    await settle(tester);
    expect(openMenuLabels(), [
      'Not K-pop',
      'Play next',
      'Add to end of queue',
      'Add to playlist…',
      'Go to album',
      'Go to artist',
      'Edit tags',
      'Trim song',
      'Save as a song file…',
      'Delete from phone',
    ]);
    await tester.tapAt(Offset.zero); // Closes the menu.
    await settle(tester);
    for (final label in [
      'Add to playlist…',
      'Go to album',
      'Go to artist',
      'Edit tags',
      'Trim song',
      'Save as a song file…',
    ]) {
      await tester.tap(find.byTooltip('More for Paper Lanterns'));
      await settle(tester);
      await tester.tap(find.text(label));
      await settle(tester);
    }
    expect(calls, [
      'add to playlist ${[seededIds[0]]}',
      'album Album A',
      'artist Made-up Band',
      'edit tags ${[seededIds[0]]}',
      'trim ${seededIds[0]}',
      'song file ${seededIds[0]}',
    ]);
  });

  testWidgets('label page: ⋮ leaves out Go to artist for an unknown artist, and unwired items', (
    tester,
  ) async {
    final actions = SongActions(
      playNext: (_) {},
      addToEndOfQueue: (_) {},
      openAlbum: (context, album) {},
      openArtist: (context, artist) {},
    );
    await show(
      tester,
      app(
        const LabelPage(labelKey: kpop),
        overrides: [songActionsProvider.overrideWithValue(actions)],
      ),
    );
    await tester.runAsync(
      () => (db.update(db.songs)..where((s) => s.id.equals(seededIds[0]))).write(
        const SongsCompanion(artist: Value('<unknown>')),
      ),
    );
    await settle(tester);
    await tester.tap(find.byTooltip('More for Paper Lanterns'));
    await settle(tester);
    expect(openMenuLabels(), [
      'Not K-pop',
      'Play next',
      'Add to end of queue',
      'Go to album',
      'Delete from phone',
    ]);
  });

  testWidgets('under "Remove animations" the analysis bar stops, so the tab settles', (
    tester,
  ) async {
    await show(tester, app(stylesTab, disableAnimations: true));
    await tester.pumpAndSettle();
    expect(find.text('3 of 4 songs analysed'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  for (final variant in themeVariants) {
    for (final (minutesLeft, timeLeft) in [
      (null, 'Working out the time left'),
      (75, 'About 1\u00A0h 15\u00A0min left'),
    ]) {
      testWidgets('Styles card while analysing: "$timeLeft" (${variant.name})', (tester) async {
        analysis = FakeAnalysis(runningProgress(3, 4, minutesLeft: minutesLeft));
        await show(
          tester,
          app(stylesTab, brightness: variant.brightness, textScale: variant.textScale),
        );
        final title = tester.getRect(find.text('3 of 4 songs analysed'));
        final time = tester.getRect(find.text(timeLeft));
        final counts = tester.getRect(find.textContaining('Counts show the songs'));
        expect(time.top, greaterThanOrEqualTo(title.bottom));
        expect(counts.top, greaterThanOrEqualTo(time.bottom));
      });
    }

    testWidgets('Styles card while waiting for charging: Start now and Undo (${variant.name})', (
      tester,
    ) async {
      analysis = FakeAnalysis(waitingProgress(3, 4));
      await show(
        tester,
        app(stylesTab, brightness: variant.brightness, textScale: variant.textScale),
      );
      await pumpMessage(tester); // A waiting bar is still.
      expect(find.text('Paused · waiting for charging'), findsOneWidget);
      expect(
        find.text('3 of 4 songs done. Counts show the songs analysed so far.'),
        findsOneWidget,
      );
      expect(find.textContaining(' left'), findsNothing);
      // Imported or saved tags are not a running analysis: no "so far".
      expect(find.text('2 songs'), findsOneWidget);
      await expectAccessibleTapTargets(tester);

      await tester.tap(find.text('Start now'));
      await tester.pump(const Duration(seconds: 1)); // The snackbar rises.
      expect(find.text('Analysing now, without waiting for charging'), findsOneWidget);
      // The test page's own Scaffold sits over the snackbar's: press Undo directly.
      tester.widget<UndoPill>(find.byType(UndoPill)).onPressed();
      await tester.pump();
      expect(analysis.calls, ['startWithoutCharging', 'waitForCharging']);
    });

    testWidgets('Styles card while analysis is not running (${variant.name})', (tester) async {
      analysis = FakeAnalysis(notRunningProgress(3, 4));
      await show(
        tester,
        app(stylesTab, brightness: variant.brightness, textScale: variant.textScale),
      );
      await tester.pumpAndSettle();
      expect(find.text('3 of 4 songs analysed'), findsOneWidget);
      expect(
        find.text(
          'Analysis is not running, so counts cover these songs only. '
          'Start it in Settings › AI features.',
        ),
        findsOneWidget,
      );
      expect(find.text('Start now'), findsNothing);
    });
  }

  for (final (name, isPaused, call, says) in [
    ('"Not now" at setup', false, 'startWithoutCharging', 'Song analysis started'),
    ('paused in Settings', true, 'resume', null),
  ]) {
    testWidgets('before any song is analysed, $name: the page starts it', (tester) async {
      await seedSongs(db, [scannedSong(1, title: 'Paper Lanterns')]);
      analysis = FakeAnalysis(notRunningProgress(0, 1, isPausedByUser: isPaused));
      await tester.pumpWidget(app(stylesTab));
      await settle(tester);
      expect(find.text('Styles show up after analysis'), findsOneWidget);
      expect(find.textContaining('It has not started yet'), findsOneWidget);
      await tester.tap(find.text('Start now'));
      await tester.pump(const Duration(seconds: 1));
      expect(analysis.calls, [call]);
      expect(find.text('Song analysis started'), says == null ? findsNothing : findsOneWidget);

      analysis.progress = runningProgress(0, 1);
      await settle(tester);
      expect(find.text('Start now'), findsNothing);
      expect(find.textContaining('It has not started yet'), findsNothing);
      expect(find.textContaining('The first ones show here soon.'), findsOneWidget);
    });
  }

  testWidgets('no Styles card once analysis is done; label page counts', (tester) async {
    analysis = FakeAnalysis(doneProgress(4));
    await show(tester, app(stylesTab));
    await tester.pumpAndSettle();
    expect(find.textContaining('songs analysed'), findsNothing);
    expect(find.textContaining('Analysing'), findsNothing);
    expect(find.textContaining('Counts show'), findsNothing);
    expect(find.text('2 songs'), findsOneWidget);
  });

  testWidgets('label page shows the same card while analysing', (tester) async {
    await show(tester, app(const LabelPage(labelKey: kpop)));
    expect(find.text('3 of 4 songs analysed'), findsOneWidget);
    expect(find.bySemanticsLabel('3 of 4 songs analysed'), findsOneWidget);
  });
}
