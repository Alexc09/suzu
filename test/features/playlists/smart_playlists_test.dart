import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/option_rows.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/data/repositories/song_facts_repository.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/features/playlists/playlist_widgets.dart';
import 'package:music_player/features/playlists/playlists_actions.dart';
import 'package:music_player/features/playlists/playlists_page.dart';
import 'package:music_player/features/playlists/smart/smart_playlist_page.dart';
import 'package:music_player/features/playlists/smart/smart_builder_page.dart';
import 'package:music_player/features/playlists/smart/smart_section.dart';
import 'package:music_player/features/playlists/smart/smart_widgets.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/double_tap.dart';
import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import 'playlist_test_kit.dart';

/// Smart playlists on screen: the Playlists tab section, the rule builder, the Add a rule sheet,
/// every kind of rule sheet, a smart playlist's page, and the names shared with normal playlists.
/// Songs are [madeUpSongs]: 0 "Paper Lanterns" and 1 "Glass River" by Made-Up Band are analysed
/// as relaxed; 4 "Sunday Static" is by The Placeholders.
final addRule = find.widgetWithText(PillButton, 'Add rule');

const needsAi = 'Needs AI features. They are off in Settings.';

void main() {
  setUpAll(loadAppFonts);

  const relaxed = SmartRule(field: SmartField.mood, op: SmartOp.isAny, values: ['relaxed']);
  const madeUpBand = SmartRule(
    field: SmartField.artist,
    op: SmartOp.isAny,
    values: ['Made-Up Band'],
  );
  const nobody = SmartRule(field: SmartField.artist, op: SmartOp.isAny, values: ['Nobody']);

  SmartPlaylistRepository repositoryOf(AppDatabase db) => SmartPlaylistRepository(
    db,
    systemClock,
    SongFactsRepository(db, const LabelTuning(), const SongTagTuning()),
    const PlayTuning(),
  );

  /// The made-up songs, two of them analysed, and [smart] smart playlists saved before the page
  /// opens (drift writes made while a page listens don't finish under the test clock).
  Future<(AppDatabase, List<int>)> seeded(
    WidgetTester tester, {
    Map<String, List<SmartRule>> smart = const {},
    List<String> playlists = const [],
  }) async =>
      await tester.runAsync(() async {
            final (db, ids) = await seededDatabase();
            for (final id in ids.take(2)) {
              await seedAnalysis(db, id, embedding: axisEmbedding(0, Random(1)), moodRelaxed: 0.9);
            }
            for (final name in playlists) {
              await PlaylistRepository(db, systemClock).create(name);
            }
            for (final MapEntry(key: name, value: rules) in smart.entries) {
              await repositoryOf(db).create(name, rules);
            }
            return (db, ids);
          })
          as (AppDatabase, List<int>);

  /// Lets the smart playlists' background work (isolates) and the database finish.
  Future<void> settleSmart(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Widget app(
    AppDatabase db, {
    bool isAiOn = true,
    bool isAnalysing = false,
    Brightness brightness = Brightness.light,
    double textScale = 1,
    List<Override> extraOverrides = const [],
  }) => pageApp(
    db,
    const PlaylistsPage(),
    brightness: brightness,
    textScale: textScale,
    overrides: [
      libraryServiceProvider.overrideWithValue(FakeLibraryService()),
      aiEnabledProvider.overrideWithValue(isAiOn),
      isAnalysisRunningProvider.overrideWithValue(isAnalysing),
      ...extraOverrides,
    ],
  );

  /// [finder] inside the open sheet (the page behind it shows song rows too).
  Finder inSheet(Finder finder) => find.descendant(of: find.byType(BottomSheet), matching: finder);

  Future<void> scrollTo(WidgetTester tester, Finder finder) =>
      tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);

  group('Playlists tab section', () {
    for (final variant in themeVariants) {
      testWidgets('with smart playlists: cards with rules and counts (${variant.name})', (
        tester,
      ) async {
        usePhoneWindow(tester);
        final (db, _) = await seeded(
          tester,
          smart: {
            'Calm band': [relaxed, madeUpBand],
            'Nobody': [nobody],
          },
        );
        await tester.pumpWidget(
          app(db, brightness: variant.brightness, textScale: variant.textScale),
        );
        await settleSmart(tester);
        await scrollTo(tester, find.text('Nobody'));
        expect(find.text('Smart playlists'), findsOneWidget);
        expect(find.text('Built from rules you set.'), findsOneWidget);
        expect(find.text('New smart playlist'), findsOneWidget);
        expect(find.text('Pick rules, like Language is Japanese'), findsOneWidget);
        expect(find.text('Calm band'), findsOneWidget);
        expect(find.text('Mood is relaxed · Artist is Made-Up Band'), findsOneWidget);
        expect(find.text('2 songs'), findsOneWidget);
        expect(find.text('No songs match'), findsOneWidget);
        await expectAccessibleTapTargets(tester);
        expect(tester.takeException(), isNull);
        await closeDatabase(tester, db);
      });
    }

    testWidgets('with no smart playlists: only the heading and the New row', (tester) async {
      usePhoneWindow(tester);
      final (db, _) = await seeded(tester);
      await tester.pumpWidget(app(db));
      await settleSmart(tester);
      await scrollTo(tester, find.text('New smart playlist'));
      expect(find.text('Smart playlists'), findsOneWidget);
      expect(find.byType(SmartPlaylistCard), findsNothing);
      await closeDatabase(tester, db);
    });

    testWidgets('AI features off: a playlist without AI rules works, one with them says why not', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final (db, _) = await seeded(
        tester,
        smart: {
          'Band': [madeUpBand],
          'Calm band': [relaxed, madeUpBand],
        },
      );
      final played = <String?>[];
      await tester.pumpWidget(
        app(
          db,
          isAiOn: false,
          extraOverrides: [
            playlistsActionsProvider.overrideWithValue(
              PlaylistsActions(
                onPlaySongs: (songIds, {startIndex = 0, listName, source, listId}) =>
                    played.add(listName),
                onExportSmartPlaylist: (_, _) {},
              ),
            ),
          ],
        ),
      );
      await settleSmart(tester);
      await scrollTo(tester, find.text('Calm band'));
      expect(find.text('New smart playlist'), findsOneWidget);
      expect(find.text('Pick rules, like Rating is 4 stars or more'), findsOneWidget);
      expect(find.text('2 songs'), findsOneWidget);
      expect(find.text(needsAi), findsOneWidget);
      expect(find.bySemanticsLabel('Play Calm band'), findsNothing);
      await expectAccessibleTapTargets(tester);
      await tester.tap(find.bySemanticsLabel('Play Band'));
      await settleSmart(tester);
      expect(played, ['Band']);

      await tester.longPress(find.text('Calm band'));
      await settleSmart(tester);
      expect(find.text('Rename'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
      expect(find.text('Export'), findsNothing);
      await tester.tapAt(const Offset(5, 5));
      await settleSmart(tester);

      await tester.tap(find.text('Calm band'));
      await settleSmart(tester);
      expect(find.text('This playlist needs AI features'), findsOneWidget);
      expect(
        find.text('AI features are off. Turn them on in Settings to use these rules.'),
        findsOneWidget,
      );
      expect(find.text('Glass River'), findsNothing);
      expect(find.byTooltip('Play'), findsNothing);
      await tester.tap(find.byTooltip('More options'));
      await settleSmart(tester);
      expect(find.text('Delete'), findsOneWidget);
      expect(find.text('Export'), findsNothing);
      await tester.tapAt(const Offset(5, 5));
      await settleSmart(tester);
      await tester.tap(find.widgetWithText(PillButton, 'Edit rules'));
      await settleSmart(tester);
      expect(find.text('Save changes'), findsOneWidget);
      expect(find.text('Glass River'), findsNothing, reason: 'no songs found by AI tags');
      await closeDatabase(tester, db);
    });

    testWidgets('AI features off: the page of a playlist without AI rules has its songs', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final (db, _) = await seeded(
        tester,
        smart: {
          'Band': [madeUpBand],
        },
      );
      await tester.pumpWidget(app(db, isAiOn: false));
      await settleSmart(tester);
      await scrollTo(tester, find.text('Band'));
      await tester.tap(find.text('Band'));
      await settleSmart(tester);
      expect(find.text('Glass River'), findsOneWidget);
      expect(find.text('This playlist needs AI features'), findsNothing);
      await closeDatabase(tester, db);
    });

    testWidgets('"so far" while analysis runs and a rule uses AI tags', (tester) async {
      usePhoneWindow(tester);
      final (db, _) = await seeded(
        tester,
        smart: {
          'Calm': [relaxed],
          'Band': [madeUpBand],
        },
      );
      await tester.pumpWidget(app(db, isAnalysing: true));
      await settleSmart(tester);
      await scrollTo(tester, find.text('Band'));
      expect(find.text('2 songs so far'), findsOneWidget); // Calm: an AI rule
      expect(find.text('2 songs'), findsOneWidget); // Band: no AI rule
      await tester.tap(find.text('Calm'));
      await settleSmart(tester);
      expect(find.textContaining('2 songs so far · '), findsOneWidget);
      await closeDatabase(tester, db);
    });
  });

  group('rule builder', () {
    testWidgets(
      'opens over the tab bar and mini player: on the root navigator (design review B01)',
      (tester) async {
        usePhoneWindow(tester);
        final (db, _) = await seeded(tester);
        // The Playlists tab inside its own tab navigator, as in the app shell.
        await tester.pumpWidget(
          pageApp(
            db,
            Navigator(
              onGenerateRoute: (_) =>
                  MaterialPageRoute<void>(builder: (_) => const PlaylistsPage()),
            ),
            overrides: [
              libraryServiceProvider.overrideWithValue(FakeLibraryService()),
              aiEnabledProvider.overrideWithValue(true),
            ],
          ),
        );
        await settleSmart(tester);
        await scrollTo(tester, find.text('New smart playlist'));
        await tester.tap(find.text('New smart playlist'));
        await settleSmart(tester);
        final builder = tester.element(find.byType(SmartBuilderPage));
        expect(Navigator.of(builder), same(Navigator.of(builder, rootNavigator: true)));
        await closeDatabase(tester, db);
      },
    );

    testWidgets('new, in a library without songs: says that there is no music', (tester) async {
      usePhoneWindow(tester);
      final db = inMemoryDatabase();
      await tester.pumpWidget(app(db));
      await settleSmart(tester);
      await scrollTo(tester, find.text('New smart playlist'));
      await tester.tap(find.text('New smart playlist'));
      await settleSmart(tester);
      expect(find.text('No rules yet. Add a rule to choose the songs.'), findsOneWidget);
      expect(find.text('There is no music in your library yet'), findsOneWidget);
      expect(find.text('No songs match'), findsNothing);
      expect(find.text('Remove a rule, or pick more values in one.'), findsNothing);
      await closeDatabase(tester, db);
    });

    testWidgets('a saved one, in a library without songs: does not blame its rules', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final db = inMemoryDatabase();
      await tester.runAsync(() => repositoryOf(db).create('Calm band', [relaxed]));
      await tester.pumpWidget(app(db));
      await settleSmart(tester);
      await scrollTo(tester, find.text('Calm band'));
      await tester.tap(find.text('Calm band'));
      await settleSmart(tester);
      expect(find.text('There is no music in your library yet'), findsOneWidget);
      expect(find.text('No songs match right now'), findsNothing);
      expect(find.widgetWithText(PillButton, 'Edit rules'), findsOneWidget);
      await closeDatabase(tester, db);
    });

    testWidgets('new: no rules, a list rule found by search, live counts, Save', (tester) async {
      usePhoneWindow(tester);
      final (db, _) = await seeded(tester);
      await tester.pumpWidget(app(db));
      await settleSmart(tester);
      await scrollTo(tester, find.text('New smart playlist'));
      await tester.tap(find.text('New smart playlist'));
      await settleSmart(tester);

      expect(find.text('New smart playlist'), findsWidgets); // page title and name
      expect(
        find.text('No rules yet, so all 5 songs match. Add a rule to narrow it down.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Save'));
      await settleSmart(tester);
      expect(find.text('Add at least one rule first'), findsOneWidget);

      await tester.tap(find.text('Add a rule'));
      await settleSmart(tester);
      expect(find.text('Songs must match every rule.'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Artist'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Artist'));
      await settleSmart(tester);

      // The list rule sheet: search, songs per value, the live line.
      expect(find.text('From your music files.'), findsOneWidget);
      expect(find.text('Artist is'), findsOneWidget);
      expect(find.text('Artist is not'), findsOneWidget);
      expect(find.text('Pick at least one to see how many songs match'), findsOneWidget);
      expect(inSheet(find.text('Made-Up Band')), findsOneWidget);
      expect(inSheet(find.text('2 songs')), findsOneWidget);
      final search = find.widgetWithText(TextField, 'Search artists');
      await tester.enterText(search, 'xyz');
      await tester.pump();
      expect(find.text('Nothing called “xyz”.'), findsOneWidget);
      await tester.enterText(search, 'place');
      await tester.pump();
      expect(inSheet(find.text('Made-Up Band')), findsNothing);
      await tester.tap(inSheet(find.text('The Placeholders')));
      await tester.pump();
      expect(find.text('1 song matches with this rule'), findsOneWidget);
      await tester.tap(find.text('Add rule'));
      await settleSmart(tester);

      expect(find.text('Artist is The Placeholders'), findsOneWidget);
      expect(find.text('1 song matches'), findsOneWidget);
      expect(find.text('Sunday Static'), findsOneWidget); // the preview row
      await tester.tap(find.text('Save'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await settleSmart(tester);
      expect(find.text('Saved “New smart playlist” · 1 song'), findsOneWidget);
      await scrollTo(tester, find.text('Artist is The Placeholders'));
      expect(find.text('1 song'), findsOneWidget);
      await closeDatabase(tester, db);
    });

    testWidgets('edit: remove a rule with Undo, a name in use is refused, Save changes', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final (db, _) = await seeded(
        tester,
        playlists: ['Road trip'],
        smart: {
          'Calm band': [relaxed, madeUpBand],
        },
      );
      await tester.pumpWidget(app(db));
      await settleSmart(tester);
      await scrollTo(tester, find.text('Calm band'));
      await tester.tap(find.text('Calm band'));
      await settleSmart(tester);
      await tester.tap(find.text('Edit rules'));
      await settleSmart(tester);

      expect(find.text('Edit rules'), findsOneWidget); // the page title
      expect(find.text('AI tag'), findsOneWidget);
      expect(find.text('Save changes'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
      await tester.tap(find.byTooltip('Remove rule: Artist is Made-Up Band'));
      await settleSmart(tester);
      expect(find.text('Removed “Artist is Made-Up Band”'), findsOneWidget);
      expect(find.byTooltip('Remove rule: Artist is Made-Up Band'), findsNothing);
      await tester.tap(find.text('Undo'));
      await settleSmart(tester);
      expect(find.byTooltip('Remove rule: Artist is Made-Up Band'), findsOneWidget);

      // A normal playlist's name is taken too (any case).
      await tester.enterText(find.byType(TextField), 'ROAD TRIP');
      await tester.tap(find.text('Save changes'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await settleSmart(tester);
      expect(find.text('You already have a playlist called “Road trip”.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '   ');
      await tester.tap(find.text('Save changes'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await settleSmart(tester);
      expect(find.text('Type a name first.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Calm');
      await tester.tap(find.text('Save changes'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await settleSmart(tester);
      // The test app's only Scaffold is under the song page, so its snackbar counts as offstage.
      // Both pages show it while one leaves: here neither lies in the shell's Scaffold.
      expect(find.text('Saved “Calm”', skipOffstage: false), findsWidgets);
      expect(find.text('Calm'), findsWidgets); // the song page's new title
      await closeDatabase(tester, db);
    });

    testWidgets('a double tap on × removes one rule', (tester) async {
      usePhoneWindow(tester);
      final (db, _) = await seeded(
        tester,
        smart: {
          'Calm band': [madeUpBand, relaxed],
        },
      );
      await tester.pumpWidget(app(db));
      await settleSmart(tester);
      await scrollTo(tester, find.text('Calm band'));
      await tester.tap(find.text('Calm band'));
      await settleSmart(tester);
      await tester.tap(find.text('Edit rules'));
      await settleSmart(tester);
      final remove = find.byTooltip(RegExp('^Remove rule'));
      expect(remove, findsNWidgets(2));
      await doubleTap(tester, remove.first);
      await settleSmart(tester);
      expect(remove, findsOneWidget);
      await closeDatabase(tester, db);
    });

    testWidgets('Rename opens the builder with the name selected', (tester) async {
      usePhoneWindow(tester);
      final (db, _) = await seeded(
        tester,
        smart: {
          'Calm band': [relaxed],
        },
      );
      await tester.pumpWidget(app(db));
      await settleSmart(tester);
      await scrollTo(tester, find.text('Calm band'));
      await tester.tap(find.text('Calm band'));
      await settleSmart(tester);
      await tester.tap(find.byTooltip('More options'));
      await settleSmart(tester);
      expect(find.text('Edit rules'), findsWidgets);
      expect(find.text('Rename'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
      await tester.tap(find.text('Rename'));
      await settleSmart(tester);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.selection, const TextSelection(baseOffset: 0, extentOffset: 9));
      expect(field.focusNode!.hasFocus, isTrue);
      await closeDatabase(tester, db);
    });
  });

  /// The rule builder alone, editing the first smart playlist.
  Widget builderApp(
    AppDatabase db, {
    bool isAiOn = true,
    int? playlistId = 1,
    List<Override> extraOverrides = const [],
  }) => pageApp(
    db,
    SmartBuilderPage(playlistId: playlistId),
    overrides: [
      ...extraOverrides,
      libraryServiceProvider.overrideWithValue(FakeLibraryService()),
      aiEnabledProvider.overrideWithValue(isAiOn),
    ],
  );

  Future<void> openField(WidgetTester tester, String name) async {
    await tester.tap(find.text('Add a rule'));
    await settleSmart(tester);
    await tester.scrollUntilVisible(find.text(name), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text(name));
    await settleSmart(tester);
  }

  testWidgets('the rule builder has no counter and the gaps of the design', (tester) async {
    usePhoneWindow(tester);
    final (db, _) = await seeded(
      tester,
      smart: {
        'Calm band': [relaxed, madeUpBand],
      },
    );
    await tester.pumpWidget(builderApp(db));
    await settleSmart(tester);
    expect(find.textContaining('/60'), findsNothing);
    final name = tester.getRect(find.byType(TextField));
    expect(name.height, 56);
    final heading = tester.getRect(find.text('Songs that match every rule'));
    expect(heading.top - name.bottom, 32);
    final button = tester.getRect(find.widgetWithText(PillButton, 'Add a rule'));
    expect(button.top - tester.getRect(find.byType(OptionIconTile).last).bottom, 32);
    await closeDatabase(tester, db);
  });

  group('Add a rule sheet', () {
    testWidgets('AI off: AI rules are off with notes; a used field says "In use"', (tester) async {
      usePhoneWindow(tester);
      final (db, _) = await seeded(
        tester,
        smart: {
          'Calm band': [relaxed, madeUpBand],
        },
      );
      await tester.pumpWidget(builderApp(db, isAiOn: false));
      await settleSmart(tester);
      expect(
        find.text(
          'AI features are off, so rules on style, mood, instruments, tempo, key, vocals '
          'and language can’t be added or changed.',
        ),
        findsOneWidget,
      );
      expect(find.text('Can’t change while AI features are off'), findsOneWidget);
      expect(find.bySemanticsLabel('Change rule: Mood is relaxed'), findsNothing);

      await tester.tap(find.text('Add a rule'));
      await settleSmart(tester);
      expect(find.text('AI tags'), findsOneWidget);
      expect(find.text('Your files and listening'), findsOneWidget);
      expect(
        find.text('AI features are off. Turn them on in Settings to use these rules.'),
        findsOneWidget,
      );
      expect(find.text('Off while AI features are off'), findsNWidgets(8));
      await tester.tap(find.text('Style'));
      await settleSmart(tester);
      expect(find.text('Songs must match every rule.'), findsOneWidget, reason: 'still open');
      await tester.scrollUntilVisible(
        find.text('In use · tap to change'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Like 4 stars or more'), findsOneWidget);
      await closeDatabase(tester, db);
    });
  });

  group('rule sheets', () {
    testWidgets('choice: checkboxes, both operators, live count; Done changes the rule', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final (db, _) = await seeded(
        tester,
        smart: {
          'Calm band': [relaxed],
        },
      );
      await tester.pumpWidget(builderApp(db));
      await settleSmart(tester);
      await tester.tap(find.bySemanticsLabel('Change rule: Mood is relaxed'));
      await settleSmart(tester);
      expect(find.text('A song can have several moods, like happy and party.'), findsOneWidget);
      expect(find.text('Mood is'), findsOneWidget);
      expect(find.text('Mood is not'), findsOneWidget);
      final ticked = find.byIcon(AppIcons.checkBox);
      expect(ticked, findsOneWidget);
      expect(find.byIcon(AppIcons.checkBoxOutlineBlank), findsNWidgets(5));
      // Value rows are the design's 56 dp (design review B03: a Checkbox made them 68).
      final row = find.ancestor(of: ticked, matching: find.byType(InkWell)).first;
      expect(tester.getSize(row).height, 56);
      expect(find.text('2 songs match with this rule'), findsOneWidget);
      await tester.tap(find.text('Mood is not'));
      await tester.pump();
      // The other songs are not analysed, so an AI rule never matches them.
      expect(find.text('No songs match with this rule'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await settleSmart(tester);
      expect(find.bySemanticsLabel('Change rule: Mood is not relaxed'), findsOneWidget);
      expect(find.text('No songs match'), findsWidgets); // the count and the empty state
      expect(find.text('Remove a rule, or pick more values in one.'), findsOneWidget);
      await closeDatabase(tester, db);
    });

    testWidgets('moods on a small phone: the count stays in view above the buttons', (
      tester,
    ) async {
      usePhoneWindow(tester, size: const Size(360, 780));
      final (db, _) = await seeded(
        tester,
        smart: {
          'Calm band': [relaxed],
        },
      );
      await tester.pumpWidget(builderApp(db));
      await settleSmart(tester);
      await tester.tap(find.bySemanticsLabel('Change rule: Mood is relaxed'));
      await settleSmart(tester);
      final count = find.text('2 songs match with this rule');
      expect(tester.getRect(count).bottom, lessThan(tester.getRect(find.text('Done')).top));
      await closeDatabase(tester, db);
    });

    testWidgets('moods: "Any of these" or "All of these" with two or more, not for "is not"', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final (db, _) = await seeded(
        tester,
        smart: {
          'Calm band': [relaxed],
        },
      );
      await tester.pumpWidget(builderApp(db));
      await settleSmart(tester);
      await tester.tap(find.bySemanticsLabel('Change rule: Mood is relaxed'));
      await settleSmart(tester);
      GlassChoice<bool> anyOrAll() => tester.widget(find.byType(GlassChoice<bool>));
      expect(find.text('Songs with'), findsOneWidget);
      expect(anyOrAll().picked, false);
      expect(anyOrAll().onPicked, isNull, reason: 'one mood needs no choice');

      await tester.ensureVisible(find.text('Party'));
      await tester.tap(find.text('Party'));
      await tester.pump();
      expect(find.text('2 songs match with this rule'), findsOneWidget);
      await tester.ensureVisible(find.text('All of these'));
      await tester.tap(find.text('All of these'));
      await tester.pump();
      expect(anyOrAll().picked, true);
      expect(find.text('No songs match with this rule'), findsOneWidget);
      await expectAccessibleTapTargets(tester);

      await tester.ensureVisible(find.text('Mood is not'));
      await tester.tap(find.text('Mood is not'));
      await tester.pump();
      expect(find.text('Songs with'), findsNothing);
      await tester.tap(find.text('Mood is'));
      await tester.pump();
      await tester.tap(find.text('Done'));
      await settleSmart(tester);
      expect(find.bySemanticsLabel('Change rule: Mood is relaxed and party'), findsOneWidget);
      await closeDatabase(tester, db);
    });

    testWidgets('number: one field, between pre-fills From and To; Type a number first', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final (db, _) = await seeded(
        tester,
        smart: {
          'Calm band': [relaxed],
        },
      );
      await tester.pumpWidget(builderApp(db));
      await settleSmart(tester);
      await openField(tester, 'Release year');
      expect(
        find.textContaining('songs have a year in their tags. The rest never match.'),
        findsOneWidget,
      );
      String typed(String label) =>
          tester.widget<TextField>(find.widgetWithText(TextField, label)).controller!.text;
      expect(typed('Year'), '2015');
      await tester.tap(find.text('Year between'));
      await tester.pump();
      expect(typed('From'), '2015');
      expect(typed('To'), '2020');
      await tester.enterText(find.widgetWithText(TextField, 'To'), '');
      await tester.pump();
      expect(find.text('Pick a number to see how many songs match'), findsOneWidget);
      expect(tester.widget<PillButton>(addRule).onPressed, isNull);
      await tester.enterText(find.widgetWithText(TextField, 'To'), '2');
      await tester.pump();
      expect(tester.widget<PillButton>(addRule).onPressed, isNotNull, reason: 'at the first digit');
      await tester.tap(find.text('Cancel'));
      await settleSmart(tester);

      await openField(tester, 'Play count');
      expect(find.text('No play history yet. It counts from your first play.'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Times'), findsOneWidget);
      await tester.tap(find.text('Add rule'));
      await settleSmart(tester);
      expect(find.bySemanticsLabel('Change rule: Played more than 10 times'), findsOneWidget);
      await closeDatabase(tester, db);
    });

    testWidgets('a rule sheet takes the keyboard away, also after it closed', (tester) async {
      usePhoneWindow(tester);
      final (db, _) = await seeded(
        tester,
        smart: {
          'Calm band': [relaxed],
        },
      );
      await tester.pumpWidget(builderApp(db));
      await settleSmart(tester);
      await tester.enterText(find.byType(TextField), 'Calm');
      await tester.pump();
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.tap(find.bySemanticsLabel('Change rule: Mood is relaxed'));
      await settleSmart(tester);
      await tester.tap(find.text('Done'));
      await settleSmart(tester);
      expect(find.byType(BottomSheet), findsNothing);
      expect(tester.testTextInput.isVisible, isFalse, reason: 'it would cover Save changes');
      await closeDatabase(tester, db);
    });

    testWidgets('a list with no values says so, and not that a search found nothing', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final (db, _) = await seeded(
        tester,
        smart: {
          'Calm band': [relaxed],
        },
      );
      await tester.runAsync(() => db.delete(db.songAnalysis).go());
      await tester.pumpWidget(builderApp(db));
      await settleSmart(tester);
      await openField(tester, 'Language');
      expect(find.text('None detected in your songs yet.'), findsOneWidget);
      await tester.enterText(inSheet(find.byType(TextField)), 'xy');
      await tester.pump();
      expect(find.text('Nothing called “xy”.'), findsOneWidget);
      await closeDatabase(tester, db);
    });

    for (final playlistId in [1, null]) {
      testWidgets('a preview song plays as the smart playlist (id $playlistId)', (tester) async {
        usePhoneWindow(tester);
        final (db, _) = await seeded(
          tester,
          smart: {
            'Calm band': [relaxed],
          },
        );
        final played = <(ListSource?, int?, String?)>[];
        await tester.pumpWidget(
          builderApp(
            db,
            playlistId: playlistId,
            extraOverrides: [
              playlistsActionsProvider.overrideWithValue(
                PlaylistsActions(
                  onPlaySongs: (songIds, {startIndex = 0, listName, source, listId}) =>
                      played.add((source, listId, listName)),
                ),
              ),
            ],
          ),
        );
        await settleSmart(tester);
        await tester.tap(find.byType(PlaylistSongRow).first);
        await settleSmart(tester);
        expect(played, [
          (
            ListSource.smartPlaylist,
            playlistId,
            playlistId == null ? 'New smart playlist' : 'Calm band',
          ),
        ]);
        await closeDatabase(tester, db);
      });
    }

    testWidgets('one value: radio rows; Add rule waits for a pick', (tester) async {
      usePhoneWindow(tester);
      final (db, _) = await seeded(
        tester,
        smart: {
          'Calm band': [relaxed],
        },
      );
      await tester.pumpWidget(builderApp(db));
      await settleSmart(tester);
      await openField(tester, 'Favourite');
      expect(find.text('Liked'), findsOneWidget);
      expect(find.text('Not liked'), findsOneWidget);
      expect(find.text('From your music files.'), findsNothing, reason: 'the user set it');
      expect(find.byIcon(AppIcons.checkBoxOutlineBlank), findsNothing);
      final semantics = tester.ensureSemantics();
      Matcher isSpoken({required bool isEnabled}) => isSemantics(
        label: 'Add rule',
        isButton: true,
        hasEnabledState: true,
        isEnabled: isEnabled,
        hasTapAction: isEnabled,
      );
      expect(tester.getSemantics(addRule), isSpoken(isEnabled: false));
      await tester.tap(find.text('Not liked'));
      await tester.pump();
      expect(tester.getSemantics(addRule), isSpoken(isEnabled: true));
      semantics.dispose();
      await tester.tap(find.text('Add rule'));
      await settleSmart(tester);
      expect(find.bySemanticsLabel('Change rule: Favourite is no'), findsOneWidget);
      await closeDatabase(tester, db);
    });
  });

  group('a smart playlist page', () {
    testWidgets('rules as chips, songs, AI note; Delete with Undo leaves the page', (tester) async {
      usePhoneWindow(tester);
      final (db, _) = await seeded(
        tester,
        smart: {
          'Calm band': [relaxed],
        },
      );
      await tester.pumpWidget(app(db));
      await settleSmart(tester);
      await scrollTo(tester, find.text('Calm band'));
      await tester.tap(find.text('Calm band'));
      await settleSmart(tester);
      expect(find.text('Edit rules'), findsOneWidget);
      // The rule chip is as wide as "Mood is relaxed", not the page (design review B02).
      final chip = tester.getRect(find.byType(RuleChip));
      expect(chip.width, lessThan(160));
      expect(
        find.text(
          'Built from rules you set. Uses AI tags, with your fixes, and updates by itself when '
          'tags change.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('2 songs · '), findsOneWidget);
      expect(find.text('Glass River'), findsOneWidget);
      expect(find.text('Paper Lanterns'), findsOneWidget);
      await expectAccessibleTapTargets(tester);

      await tester.tap(find.byTooltip('More options'));
      await settleSmart(tester);
      await tester.tap(find.text('Delete'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await settleSmart(tester);
      expect(find.text('Deleted playlist “Calm band”'), findsOneWidget);
      expect(find.byType(SmartPlaylistPage), findsNothing);
      await tester.tap(find.text('Undo'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await settleSmart(tester);
      await scrollTo(tester, find.text('Calm band'));
      expect(find.text('Calm band'), findsOneWidget);
      await closeDatabase(tester, db);
    });

    testWidgets('the ⋮ menu has Export for a playlist with songs, and it opens the export', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final (db, _) = await seeded(
        tester,
        smart: {
          'Calm band': [relaxed],
        },
      );
      final exported = <int>[];
      await tester.pumpWidget(
        app(
          db,
          extraOverrides: [
            playlistsActionsProvider.overrideWithValue(
              PlaylistsActions(onExportSmartPlaylist: (context, id) => exported.add(id)),
            ),
          ],
        ),
      );
      await settleSmart(tester);
      await scrollTo(tester, find.text('Calm band'));
      await tester.tap(find.text('Calm band'));
      await settleSmart(tester);
      await tester.tap(find.byTooltip('More options'));
      await settleSmart(tester);
      await tester.tap(find.text('Export'));
      await settleSmart(tester);
      expect(exported, hasLength(1));
      await closeDatabase(tester, db);
    });

    testWidgets('empty: "No songs match right now" with Edit rules', (tester) async {
      usePhoneWindow(tester);
      final (db, _) = await seeded(
        tester,
        smart: {
          'Nobody': [nobody],
        },
      );
      await tester.pumpWidget(app(db));
      await settleSmart(tester);
      await scrollTo(tester, find.text('Nobody'));
      await tester.tap(find.text('Nobody'));
      await settleSmart(tester);
      expect(find.text('No songs match right now'), findsOneWidget);
      expect(find.text('Change the rules to let more songs in.'), findsOneWidget);
      expect(find.widgetWithText(PillButton, 'Edit rules'), findsOneWidget);
      await closeDatabase(tester, db);
    });
  });

  testWidgets('New playlist refuses a smart playlist name', (tester) async {
    usePhoneWindow(tester);
    final (db, _) = await seeded(
      tester,
      smart: {
        'Calm band': [relaxed],
      },
    );
    await tester.pumpWidget(app(db));
    await settleSmart(tester);
    await tester.tap(find.text('New playlist'));
    await settleSmart(tester);
    await tester.enterText(find.byType(TextField), 'calm BAND');
    await tester.pump();
    expect(find.text('You already have a playlist called “Calm band”.'), findsOneWidget);
    await closeDatabase(tester, db);
  });
}
