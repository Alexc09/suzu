import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/settings_group.dart';
import 'package:music_player/data/chords/known_progressions.dart';
import 'package:music_player/data/chords/library_progressions.dart';
import 'package:music_player/data/chords/own_progression.dart';
import 'package:music_player/platform/library_chords_service.dart';
import 'package:music_player/shared/progressions/chord_progressions_page.dart';
import 'package:music_player/shared/progressions/open_progressions.dart';
import 'package:music_player/shared/progressions/own_progression_editor_page.dart';
import 'package:music_player/shared/progressions/progression_entry.dart';
import 'package:music_player/shared/progressions/progression_facts.dart';
import 'package:music_player/shared/song_lists/filter_parts.dart';

import '../../core/ui_test_kit.dart';
import '../../data/chords/library_progressions_kit.dart';
import 'progressions_page_kit.dart';

final _l10n = AppLocalizationsEn();

final _evening = ownOf('Slow evening', const [
  OwnStep(4),
  OwnStep(5),
  OwnStep(3),
  OwnStep(6, isMinor: true),
  OwnStep(2),
  OwnStep(5),
]);

/// Stands for a heading in the list of what the page shows.
const _heading = '#';

/// So tall that the lazy list builds every entry.
const _wholePage = Size(412, 9000);

void main() {
  setUpAll(loadAppFonts);

  Finder entry(String name) => find.byWidgetPredicate(
    (widget) => widget is ProgressionEntry && widget.name == name,
    description: 'entry $name',
  );
  Finder loop(String numbers) => find.byWidgetPredicate(
    (widget) =>
        widget is ProgressionEntry && widget.name == null && widget.numbers.join('-') == numbers,
    description: 'loop $numbers',
  );
  Finder textIn(Finder entry, String text) => find.descendant(of: entry, matching: find.text(text));

  test('each name once, in the groups of the file; loops without a name apart', () {
    final lists = progressionListsOf(realKnownProgressions);
    expect(
      {for (final group in ProgressionGroup.values) group: lists.named[group]?.length ?? 0},
      {
        ProgressionGroup.pop: 6,
        ProgressionGroup.japanesePop: 3,
        ProgressionGroup.kPop: 0,
        ProgressionGroup.cityPop: 1,
        ProgressionGroup.jazz: 11,
        ProgressionGroup.gospelSoul: 2,
        ProgressionGroup.bluesRock: 13,
        ProgressionGroup.folkCountry: 0,
        ProgressionGroup.latinFlamenco: 1,
        ProgressionGroup.electronic: 0,
        ProgressionGroup.filmGames: 1,
        ProgressionGroup.classical: 4,
      },
    );
    expect(lists.loops.map((loop) => loop.numbers), [
      '1-5-4', '4-5-6', '6-4-1', '6-5-4', '2-3-6', '1-5-6', '6-5-4-1', '1-4-6-5', //
      '1-3-6-4', '1-3-6-4', '1-4-5-4', '1-5-4-5', '1-3-4-5', '6-1-5-2', '1-5-2-4', '1-2-3-4', //
      '1-6-4-2', '3-4-5-6', '4-4-3-6', '6-2-3', '1-♭3-4',
    ]);
  });

  for (final variant in themeVariants) {
    for (final width in [360.0, 412.0]) {
      testWidgets('shows everything (${variant.name}, $width wide)', (tester) async {
        usePhoneWindow(tester, size: Size(width, variant.textScale > 1 ? 20000 : 9000));
        await tester.pumpWidget(
          progressionsApp(
            const ChordProgressionsPage(),
            own: FakeOwnProgressions([_evening]),
            brightness: variant.brightness,
            textScale: variant.textScale,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ProgressionEntry), findsNWidgets(1 + 42 + 21));
        for (final heading in [
          'Yours',
          'Pop',
          'Japanese pop',
          'City pop',
          'Jazz',
          'Gospel and soul',
          'Blues and rock',
          'Latin and flamenco',
          'Film and games',
          'Classical and baroque',
          'Common loops',
        ]) {
          expect(find.widgetWithText(GroupLabel, heading), findsOneWidget);
        }
        expect(
          find.text(
            'Only your 42 songs with chords can match. Each number is a step of the scale. '
            '6 known chord progressions detected.',
          ),
          findsOneWidget,
        );
        expect(textIn(entry('Axis progression'), '17 songs'), findsOneWidget);
        expect(textIn(entry('50s progression'), '1 song'), findsOneWidget);
        expect(textIn(entry('Lament'), 'None of your songs yet'), findsOneWidget);
        expect(textIn(entry('Slow evening'), '8 songs'), findsOneWidget);
        expect(textIn(loop('1-4-6-5'), '7 songs'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await expectAccessibleTapTargets(tester);
      });
    }
  }

  /// The headings and entries of the page, from top to bottom.
  List<String> shownList(WidgetTester tester) => [
    for (final widget in tester.widgetList(
      find.byWidgetPredicate((widget) => widget is GroupLabel || widget is ProgressionEntry),
    ))
      if (widget is ProgressionEntry) widget.name ?? widget.numbers.join('-') else _heading,
  ];
  List<String> headings(WidgetTester tester) => [
    for (final label in tester.widgetList<GroupLabel>(find.byType(GroupLabel))) label.label,
  ];
  Finder genre(String name) => find.widgetWithText(FilterChip, name);
  Set<String> genresOn(WidgetTester tester) => {
    for (final chip in tester.widgetList<SteadyFilterChip>(find.byType(SteadyFilterChip)))
      if (chip.isSelected) chip.label,
  };

  /// Scrolls the row of buttons, not the page: that would put it behind the bar.
  Future<void> showInRow(WidgetTester tester, Finder button) async {
    final element = tester.element(button);
    await Scrollable.of(
      element,
      axis: Axis.horizontal,
    ).position.ensureVisible(element.renderObject!, alignment: 0.5);
    await tester.pump();
  }

  Future<void> tapGenre(WidgetTester tester, String name) async {
    await showInRow(tester, genre(name));
    await tester.tap(genre(name));
    await tester.pumpAndSettle();
  }

  Future<void> openPage(WidgetTester tester, {Size size = _wholePage}) async {
    usePhoneWindow(tester, size: size);
    await tester.pumpWidget(
      progressionsApp(const ChordProgressionsPage(), own: FakeOwnProgressions([_evening])),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('genre buttons toggle, several at once; without any, All is on again', (
    tester,
  ) async {
    await openPage(tester);
    expect(genresOn(tester), {'All'});
    final all = shownList(tester);

    await tapGenre(tester, 'City pop');
    expect(genresOn(tester), {'City pop'});
    expect(headings(tester), ['City pop', 'Common loops']);
    expect(shownList(tester), [
      _heading,
      'Royal road',
      'Turnaround',
      'A Train progression',
      'City pop descent',
      'Just the Two of Us progression',
      'Plagal sigh',
      'Stepwise descent',
      'Two-five-one',
      _heading,
      '1-2-3-4',
      '4-4-3-6',
    ]);
    expect(find.text('Add your own progression'), findsNothing);

    await tapGenre(tester, 'Jazz');
    expect(genresOn(tester), {'City pop', 'Jazz'});
    expect(headings(tester), ['City pop', 'Jazz', 'Common loops']);
    expect(shownList(tester).take(8), [
      _heading,
      'Royal road',
      'City pop descent',
      'Just the Two of Us progression',
      'Plagal sigh',
      'Stepwise descent',
      _heading,
      'Turnaround',
    ]);
    expect(entry('Two-five-one'), findsOneWidget);

    await tapGenre(tester, 'City pop');
    await tapGenre(tester, 'Jazz');
    expect(genresOn(tester), {'All'});
    expect(shownList(tester), all);

    await tapGenre(tester, 'Pop');
    expect(headings(tester), ['Pop', 'Common loops']);
    await tapGenre(tester, 'Blues and rock');
    await tapGenre(tester, 'All');
    expect(genresOn(tester), {'All'});
    expect(shownList(tester), all);
    await tapGenre(tester, 'All');
    expect(genresOn(tester), {'All'});
  });

  testWidgets('every group: most songs first, then A to Z', (tester) async {
    await openPage(tester);
    final shown = shownList(tester);
    List<String> after(String first, int count) =>
        shown.skip(shown.indexOf(first)).take(count).toList();
    expect(after('Axis progression', 4), [
      'Axis progression',
      '50s progression',
      'Hopscotch progression',
      'Pachelbel’s Canon',
    ]);
    expect(after('1-4-6-5', 5), ['1-4-6-5', '1-3-6-4', '1-2-3-4', '1-3-4-5', '1-3-6-4']);
    expect(after('Mixolydian vamp', 4), [
      'Mixolydian vamp',
      '8-bar blues',
      '12-bar blues',
      '16-bar blues',
    ]);
  });

  testWidgets('entries stay in place while songs are worked out; only the counts change', (
    tester,
  ) async {
    usePhoneWindow(tester, size: _wholePage);
    final libraries = StreamController<LibraryProgressions>();
    addTearDown(libraries.close);
    final own = FakeOwnProgressions([
      _evening,
      ownOf('Early train', const [OwnStep(1), OwnStep(2), OwnStep(4)], day: 2),
    ]);
    await tester.pumpWidget(
      progressionsApp(const ChordProgressionsPage(), own: own, libraries: libraries.stream),
    );
    await tester.pumpAndSettle();
    libraries.add(libraryOf({'fifties': 2, 'own-1': 1}, waiting: 5));
    await tester.pumpAndSettle();
    final shown = shownList(tester);
    expect(shown.take(5), [_heading, 'Slow evening', 'Early train', _heading, '50s progression']);

    libraries.add(libraryOf({'fifties': 2, 'axis': 9, 'own-2': 7}));
    await tester.pumpAndSettle();
    expect(textIn(entry('Axis progression'), '9 songs'), findsOneWidget);
    expect(shownList(tester), shown);

    await tapGenre(tester, 'Pop');
    expect(shownList(tester)[1], '50s progression');
    await tapGenre(tester, 'All');

    await own.add('Rainy day', const [OwnStep(1), OwnStep(2), OwnStep(3)]);
    await tester.pumpAndSettle();
    expect(shownList(tester).take(4), [_heading, 'Rainy day', 'Slow evening', 'Early train']);
  });

  testWidgets('a genre button takes touches above and below it, and says whether it is on', (
    tester,
  ) async {
    await openPage(tester, size: phoneSize);
    final button = tester.getRect(genre('Pop'));
    expect(button.height, lessThan(48));
    await tester.tapAt(Offset(button.center.dx, button.center.dy - 23));
    await tester.pumpAndSettle();
    expect(genresOn(tester), {'Pop'});
    await tester.tapAt(Offset(button.center.dx, button.center.dy + 23));
    await tester.pumpAndSettle();
    expect(genresOn(tester), {'All'});
    expect(find.semantics.byLabel('All'), isSemantics(isSelected: true, hasTapAction: true));
    expect(find.semantics.byLabel('Pop').first, isSemantics(isSelected: false, hasTapAction: true));
    await expectAccessibleTapTargets(tester);
  });

  for (final language in AppLocalizations.supportedLocales) {
    for (final direction in TextDirection.values) {
      testWidgets('genre buttons at 320 wide and 200% text: $language, ${direction.name}', (
        tester,
      ) async {
        usePhoneWindow(tester, size: const Size(320, 640));
        await tester.pumpWidget(
          progressionsApp(
            const ChordProgressionsPage(),
            own: FakeOwnProgressions(),
            textScale: 2,
            textDirection: direction,
            locale: language,
          ),
        );
        await tester.pumpAndSettle();
        final last = find.byType(SteadyFilterChip).last;
        await showInRow(tester, last);
        await tester.tap(last);
        await tester.pumpAndSettle();
        expect(tester.widget<SteadyFilterChip>(last).isSelected, isTrue);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('those with the same numbers say how they differ', (tester) async {
    usePhoneWindow(tester, size: _wholePage);
    await tester.pumpWidget(
      progressionsApp(const ChordProgressionsPage(), own: FakeOwnProgressions()),
    );
    await tester.pumpAndSettle();
    for (final (name, line) in [
      ('Andalusian cadence', 'Ends on a major chord.'),
      ('Lament', 'Ends on a minor chord.'),
      ('12-bar blues', 'Chords last 6, 2, 2, 1 and 1 bars.'),
      ('16-bar blues', 'Chords last 10, 2, 2, 1 and 1 bars.'),
    ]) {
      expect(textIn(entry(name), line), findsOneWidget);
    }
    expect(textIn(loop('1-3-6-4').first, 'The 3 is a major chord.'), findsOneWidget);
    expect(textIn(loop('1-3-6-4').last, 'The 3 is a minor chord.'), findsOneWidget);
  });

  testWidgets('a longer form of a progression and the one in a minor key are under it', (
    tester,
  ) async {
    usePhoneWindow(tester, size: _wholePage);
    await tester.pumpWidget(
      progressionsApp(const ChordProgressionsPage(), own: FakeOwnProgressions([_evening])),
    );
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(
        RegExp(
          r'^4, 5, 3, 6, Royal road\..* Also 4, 5, 3, 6, 2, 5, 1\. '
          r'In a minor key 6, 7, 5, 1; 6, 7, 5, 1, 4, 7, 3$',
        ),
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp('In a minor key 1, 4, 7, 6, 7, 5\$')), findsOneWidget);
    await savePicture(tester, 'page-forms');
  });

  testWidgets('while songs wait, "none" is not said', (tester) async {
    usePhoneWindow(tester, size: _wholePage);
    await tester.pumpWidget(
      progressionsApp(
        const ChordProgressionsPage(),
        own: FakeOwnProgressions([_evening]),
        library: libraryOf({'axis': 2}, waiting: 3),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('None of your songs yet'), findsNothing);
    expect(textIn(entry('Axis progression'), '2 songs'), findsOneWidget);
    expect(find.textContaining(_l10n.progressionWorkingOut), findsOneWidget);
  });

  testWidgets('no songs with chords', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      progressionsApp(
        const ChordProgressionsPage(),
        own: FakeOwnProgressions(),
        library: LibraryProgressions.none,
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        'No songs have chords yet. Play a song and open Chords on Now playing. '
        'Each number is a step of the scale.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('no songs with chords: a row opens the sheet that analyses all, then says how far', (
    tester,
  ) async {
    usePhoneWindow(tester);
    var openCount = 0;
    Future<void> show(
      LibraryProgressions library, {
      LibraryChordsStatus run = LibraryChordsStatus.none,
      bool isAiOn = true,
    }) async {
      await tester.pumpWidget(
        progressionsApp(
          const ChordProgressionsPage(),
          key: UniqueKey(),
          own: FakeOwnProgressions(),
          library: library,
          openAllChords: (_, _) => openCount++,
          chordsRun: run,
          isAiOn: isAiOn,
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(LibraryProgressions.none);
    await tester.tap(find.text('Analyse chords for all songs'));
    expect(openCount, 1);
    await savePicture(tester, 'page-no-chords');

    await show(
      LibraryProgressions.none,
      run: const LibraryChordsStatus(
        activity: LibraryChordsActivity.running,
        doneCount: 3,
        totalCount: 580,
      ),
    );
    expect(find.text('3 of 580 songs'), findsOneWidget);
    await tester.tap(find.text('Analysing chords for all songs'));
    expect(openCount, 1);

    await show(LibraryProgressions.none, isAiOn: false);
    expect(find.text('Analyse chords for all songs'), findsNothing, reason: 'the run would wait');
    await show(libraryOf(const {}, waiting: 1));
    expect(find.text('Analyse chords for all songs'), findsNothing);
    await show(libraryOf(sampleSongCounts));
    expect(find.text('Analyse chords for all songs'), findsNothing);
  });

  testWidgets('the screen reader hears an entry as one', (tester) async {
    usePhoneWindow(tester, size: _wholePage);
    await tester.pumpWidget(
      progressionsApp(const ChordProgressionsPage(), own: FakeOwnProgressions([_evening])),
    );
    await tester.pumpAndSettle();
    expect(find.semantics.byLabel('1, flat 7, 4, Mixolydian vamp. 2 songs'), findsOne);
    expect(
      find.semantics.byLabel('1, 5, 6, 4, Axis progression. 17 songs. In a minor key 1, 6, 3, 7'),
      findsOne,
    );
    expect(find.byTooltip('Edit Slow evening'), findsOneWidget);
    expect(find.semantics.byLabel(RegExp('^1, 3, 6, 4.*The 3 is a major chord. In a minor key')), findsOne);
    expect(find.semantics.byLabel(RegExp(r'\.\.')), findsNothing);
  });

  testWidgets('one that was just made shows no count until its songs are known', (tester) async {
    usePhoneWindow(tester, size: _wholePage);
    final own = FakeOwnProgressions([_evening]);
    await tester.pumpWidget(progressionsApp(const ChordProgressionsPage(), own: own));
    await tester.pumpAndSettle();
    await own.add('Rainy day', const [OwnStep(1), OwnStep(2), OwnStep(3)]);
    await tester.pumpAndSettle();
    expect(textIn(entry('Rainy day'), 'None of your songs yet'), findsNothing);
    expect(textIn(entry('Axis progression'), '17 songs'), findsOneWidget);
  });

  Finder chevronIn(Finder entry) =>
      find.descendant(of: entry, matching: find.byIcon(AppIcons.chevronRight));

  testWidgets('a tap opens the songs; the pencil stays its own button', (tester) async {
    usePhoneWindow(tester, size: _wholePage);
    final opened = <String>[];
    await tester.pumpWidget(
      progressionsApp(
        const ChordProgressionsPage(),
        own: FakeOwnProgressions([_evening]),
        openSongs: (context, id) => opened.add(id),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(entry('Axis progression'));
    await tester.tap(entry('Slow evening'));
    await tester.tap(loop('1-4-6-5'));
    expect(opened, ['axis', 'own-1', 'loop-1-4-6m-5']);
    for (final tappable in [entry('Axis progression'), entry('Slow evening'), loop('1-4-6-5')]) {
      expect(chevronIn(tappable), findsOneWidget);
    }
    final spoken = find.semantics.byLabel(RegExp('^1, 5, 6, 4, Axis progression'));
    expect(spoken, isSemantics(isButton: true, hasTapAction: true));
    tester.semantics.tap(spoken);
    expect(opened.last, 'axis');
    expect(opened, hasLength(4));

    await tester.tap(find.byTooltip('Edit Slow evening'));
    await tester.pumpAndSettle();
    expect(opened, hasLength(4));
    expect(find.byType(OwnProgressionEditorPage), findsOneWidget);
  });

  testWidgets('one without songs, or that nobody has counted yet, opens nothing', (tester) async {
    usePhoneWindow(tester, size: _wholePage);
    final opened = <String>[];
    Future<void> show(LibraryProgressions library) async {
      await tester.pumpWidget(
        progressionsApp(
          key: UniqueKey(),
          const ChordProgressionsPage(),
          own: FakeOwnProgressions(),
          library: library,
          openSongs: (context, id) => opened.add(id),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(entry('Lament'));
      expect(chevronIn(entry('Lament')), findsNothing);
      expect(
        find.semantics.byLabel(RegExp('Lament')),
        isSemantics(isButton: false, hasTapAction: false),
      );
    }

    await show(libraryOf({'axis': 2}));
    await show(libraryOf({'axis': 2}, waiting: 3));
    expect(opened, isEmpty);
    expect(chevronIn(entry('Axis progression')), findsOneWidget);
  });

  testWidgets('Back returns to the sheet it was opened from', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      progressionsApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              builder: (context) => TextButton(
                onPressed: () => openChordProgressions(context),
                child: const Text('In the sheet'),
              ),
            ),
            child: const Text('Open the sheet'),
          ),
        ),
        own: FakeOwnProgressions(),
      ),
    );
    await tester.tap(find.text('Open the sheet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('In the sheet'));
    await tester.pumpAndSettle();
    expect(find.byType(ChordProgressionsPage), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(ChordProgressionsPage), findsNothing);
    expect(find.text('In the sheet').hitTestable(), findsOneWidget);
  });

  for (final (name, brightness, size, scale, direction) in [
    ('page-light', Brightness.light, phoneSize, 1.0, TextDirection.ltr),
    ('page-dark', Brightness.dark, phoneSize, 1.0, TextDirection.ltr),
    ('page-360', Brightness.light, const Size(360, 780), 1.0, TextDirection.ltr),
    ('page-200', Brightness.light, const Size(360, 780), 2.0, TextDirection.ltr),
    ('page-rtl', Brightness.light, phoneSize, 1.0, TextDirection.rtl),
    ('page-landscape', Brightness.light, const Size(891, 411), 1.0, TextDirection.ltr),
  ]) {
    testWidgets('looks: $name', (tester) async {
      usePhoneWindow(tester, size: size);
      await tester.pumpWidget(
        progressionsApp(
          const ChordProgressionsPage(),
          own: FakeOwnProgressions([
            _evening,
            ownOf('Dark corner', const [
              OwnStep(1),
              OwnStep(7, accidental: -1),
              OwnStep(6),
            ], day: 2),
          ]),
          brightness: brightness,
          textScale: scale,
          textDirection: direction,
        ),
      );
      await tester.pumpAndSettle();
      await savePicture(tester, name);
      await tester.scrollUntilVisible(
        find.text('Common loops'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
      await tester.pumpAndSettle();
      await savePicture(tester, '$name-loops');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('looks: genres', (tester) async {
    await openPage(tester, size: phoneSize);
    await savePicture(tester, 'genres-all');
    await tapGenre(tester, 'City pop');
    await savePicture(tester, 'genres-city-pop');
    await tapGenre(tester, 'Jazz');
    await savePicture(tester, 'genres-city-pop-jazz');
  });
}
