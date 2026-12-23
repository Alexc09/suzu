import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/widgets/chords_icon.dart';
import 'package:music_player/core/widgets/option_rows.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/chords/library_progressions.dart';
import 'package:music_player/data/chords/library_progressions_repository.dart';
import 'package:music_player/data/chords/own_progression.dart';
import 'package:music_player/data/chords/own_progressions_repository.dart';
import 'package:music_player/data/logic/song_filter.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/features/playlists/smart/add_rule_sheet.dart';
import 'package:music_player/features/playlists/smart/rule_sheet.dart';
import 'package:music_player/features/playlists/smart/rule_value_row.dart';
import 'package:music_player/features/playlists/smart/smart_wording.dart';
import 'package:music_player/shared/song_lists/progression_pages.dart';

import '../../core/ui_test_kit.dart';
import '../../data/chords/library_progressions_kit.dart';
import '../../data/chords/own_progressions_kit.dart';

List<OptionRow> _rows(WidgetTester tester) =>
    tester.widgetList<OptionRow>(find.byType(OptionRow)).toList();

/// [sheet] over a library of songs 1 to 4 with these progressions.
Future<void> _open(
  WidgetTester tester,
  Widget sheet,
  Map<int, Set<String>> names, {
  Brightness brightness = Brightness.light,
  double textScale = 1,
  Size size = phoneSize,
  Stream<List<OwnProgression>> own = const Stream.empty(),
  Set<int> waiting = const {},
  ProgressionPages pages = const ProgressionPages(),
}) async {
  usePhoneWindow(tester, size: size);
  final library = SmartLibrary(
    songs: [
      for (var id = 1; id <= 4; id++)
        LibrarySong(
          id: id,
          mediaStoreId: id,
          title: 'Song $id',
          artist: 'Artist',
          album: 'Album',
          relativePath: 'Music/',
          durationMs: 200000,
          dateAddedSec: 1700000000,
        ),
    ],
    labels: SmartLibrary.empty.labels,
    factsBySongId: const {},
    progressions: LibraryProgressions(
      namesBySongId: names,
      waitingSongIds: waiting,
      ownIds: const {'own-rainyday', 'own-bridgeidea'},
    ),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        smartLibraryProvider.overrideWith((ref) async => library),
        knownProgressionsProvider.overrideWithValue(realKnownProgressions),
        ownProgressionsProvider.overrideWith((ref) => own),
        progressionPagesProvider.overrideWithValue(pages),
        isAnalysisRunningProvider.overrideWithValue(false),
        aiEnabledProvider.overrideWithValue(true),
        hasProgressionsFailedProvider.overrideWithValue(false),
      ],
      child: themedApp(sheet, brightness: brightness, textScale: textScale),
    ),
  );
  await tester.pumpAndSettle();
}

class _Progressions extends Notifier<LibraryProgressions> {
  static const _names = {
    1: {'axis'},
    2: {'turnaround'},
  };

  @override
  LibraryProgressions build() =>
      const LibraryProgressions(namesBySongId: _names, waitingSongIds: {3});

  void finish() => state = const LibraryProgressions(
    namesBySongId: {
      ..._names,
      3: {'axis'},
    },
  );
}

final _progressions = NotifierProvider<_Progressions, LibraryProgressions>(_Progressions.new);

/// The rule sheet of "Chord progression".
void main() {
  setUpAll(loadAppFonts);

  Future<void> openSheet(
    WidgetTester tester,
    Map<int, Set<String>> names, {
    List<String> picked = const [],
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) => _open(
    tester,
    RuleSheet(
      rule: SmartRule(field: SmartField.progression, op: SmartOp.isAny, values: picked),
      isNew: true,
      otherRules: const [],
    ),
    names,
    brightness: brightness,
    textScale: textScale,
  );

  const names = {
    1: {'axis'},
    2: {'axis', 'turnaround'},
    3: <String>{},
  };

  for (final variant in themeVariants) {
    testWidgets('lists the names with their songs, and a tick moves nothing (${variant.name})', (
      tester,
    ) async {
      await openSheet(tester, names, brightness: variant.brightness, textScale: variant.textScale);
      expect(
        find.text('Only your 3 songs with chords can match. Each number is a step of the scale.'),
        findsOneWidget,
      );
      List<String> rows() => [for (final row in _rows(tester)) row.title];
      const inOrder = ['1-5-6-4 · Axis progression', '1-6-2-5 · Turnaround'];
      expect(rows(), inOrder);
      await tester.ensureVisible(find.text(inOrder.last));
      await tester.tap(find.text(inOrder.last));
      await tester.pumpAndSettle();
      expect(rows(), inOrder);
      expect(find.textContaining('song matches', findRichText: true), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a common loop without a usual name: only its numbers, here and in the rule', (
    tester,
  ) async {
    const id = 'loop-1-4-6m-5';
    await openSheet(tester, const {
      1: {'axis'},
      2: {id},
      3: {id},
    });
    expect(
      [for (final row in _rows(tester)) (row.title, row.subtitle)],
      [('1-5-6-4 · Axis progression', '1 song'), ('1-4-6-5', 'Common pop loop · 2 songs')],
      reason: 'the names first, though the loop has more songs',
    );
    final wording = SmartWording(AppLocalizationsEn(), realKnownProgressions);
    expect(wording.ruleValue(SmartField.progression, id), '1-4-6-5');
    expect(wording.spoken.ruleValue(SmartField.progression, id), '1, 4, 6, 5');
    String? reasonFor(String id) => wording.noMatchReason(
      [
        SmartRule(field: SmartField.progression, op: SmartOp.isAny, values: [id]),
      ],
      null,
      waitingSongCount: 0,
      analysisText: '',
    );
    expect(reasonFor(id), isNull);
    expect(reasonFor('loop-fromANewerApp'), isNotNull);
  });

  testWidgets('progressions of as many songs keep the order of Filter songs when ticked', (
    tester,
  ) async {
    await openSheet(
      tester,
      const {
        1: {'royalRoad', 'fifties'},
        2: {'turnaround', 'axis'},
        3: {'axis'},
      },
      picked: ['royalRoad'],
    );
    const inOrder = [
      '1-5-6-4 · Axis progression',
      '1-6-2-5 · Turnaround',
      '1-6-4-5 · 50s progression',
      '4-5-3-6 · Royal road',
    ];
    expect([for (final row in _rows(tester)) row.title], inOrder);
    await tester.tap(find.text(inOrder[2]));
    await tester.pumpAndSettle();
    expect([for (final row in _rows(tester)) row.title], inOrder);
  });

  testWidgets('without songs with chords it says how to get them, with nothing to pick', (
    tester,
  ) async {
    await openSheet(tester, const {});
    expect(
      find.text(
        'No songs have chords yet. Play a song and open Chords on Now playing. '
        'Once its chords are ready, you can use this rule.',
      ),
      findsOneWidget,
    );
    expect(find.byType(OptionRow), findsNothing);
    expect(find.byType(FilterChip), findsNothing);
  });

  testWidgets('no row moves when the last names are worked out', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          smartLibraryProvider.overrideWith(
            (ref) async => SmartLibrary.empty.withProgressions(ref.watch(_progressions)),
          ),
          knownProgressionsProvider.overrideWithValue(realKnownProgressions),
          ownProgressionsProvider.overrideWith((ref) => const Stream.empty()),
          isAnalysisRunningProvider.overrideWithValue(false),
          aiEnabledProvider.overrideWithValue(true),
          hasProgressionsFailedProvider.overrideWithValue(false),
        ],
        child: themedApp(
          Builder(
            builder: (context) => TextButton(
              // The real sheet: it stands on the bottom of the screen.
              onPressed: () => showRuleSheet(
                context,
                rule: const SmartRule(
                  field: SmartField.progression,
                  op: SmartOp.isAny,
                  values: ['axis', 'turnaround'],
                ),
                isNew: true,
                otherRules: const [],
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final message = find.textContaining('Suzu is still working out');
    List<Offset> places() => [
      for (final row in find.byType(OptionRow).evaluate())
        tester.getTopLeft(find.byWidget(row.widget)),
    ];
    final before = places();
    expect(before, hasLength(2));
    expect(tester.getTopLeft(message).dy, greaterThan(before.last.dy));

    ProviderScope.containerOf(
      tester.element(find.byType(RuleSheet)),
    ).read(_progressions.notifier).finish();
    await tester.pumpAndSettle();
    expect(message.hitTestable(), findsNothing);
    expect(find.semantics.byLabel(RegExp('still working out')), findsNothing);
    expect(places(), before);
  });

  testWidgets('a count that nobody knows yet is not 0', (tester) async {
    await _open(
      tester,
      const RuleSheet(
        rule: SmartRule(
          field: SmartField.progression,
          op: SmartOp.isAny,
          values: ['axis', 'canon', 'own-gone'],
        ),
        isNew: true,
        otherRules: [],
      ),
      names,
      waiting: {1, 2, 3},
      own: Stream.value([
        ownProgression('Rainy day', ['1', '4', '6m', '5']),
      ]),
    );
    final subtitles = {for (final row in _rows(tester)) row.title: row.subtitle};
    expect(subtitles['1-4-6-5 · Rainy day'], 'Yours');
    expect(subtitles['1-5-6-4 · Axis progression'], '2 songs');
    expect(subtitles['Deleted progression'], '0 songs');
    expect(subtitles.values.where((subtitle) => subtitle == ''), hasLength(1));
    expect(
      {for (final row in find.byType(OptionRow).evaluate()) row.size!.height},
      hasLength(1),
      reason: 'no row moves when its count comes',
    );
  });

  group('the user\'s own', () {
    final rainyDay = ownProgression('Rainy day', ['1', '4', '6m', '5']);
    final bridge = ownProgression('Bridge idea', ['4', '5', '3']);

    /// The real sheet over a page, so that "back" has somewhere to go.
    Future<void> openOver(
      WidgetTester tester,
      StreamController<List<OwnProgression>> own, {
      required ProgressionPages pages,
      Map<int, Set<String>>? songs,
      Brightness brightness = Brightness.light,
      double textScale = 1,
    }) async {
      await _open(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showRuleSheet(
              context,
              rule: SmartRule.start(SmartField.progression),
              isNew: true,
              otherRules: const [],
            ),
            child: const Text('open'),
          ),
        ),
        songs ?? names,
        own: own.stream,
        pages: pages,
        size: const Size(360, 800),
        brightness: brightness,
        textScale: textScale,
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    Future<void> pushPage(BuildContext context) => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('the page'))));
    Future<void> goBack(WidgetTester tester) async {
      Navigator.of(tester.element(find.text('the page'))).pop();
      await tester.pumpAndSettle();
    }

    List<String> titles(WidgetTester tester) => [for (final row in _rows(tester)) row.title];

    for (final variant in themeVariants) {
      testWidgets('come first, also without songs (${variant.name})', (tester) async {
        final own = StreamController<List<OwnProgression>>()..add([bridge, rainyDay]);
        addTearDown(own.close);
        await openOver(
          tester,
          own,
          pages: const ProgressionPages(),
          songs: {
            1: {'axis', rainyDay.id},
            2: {'loop-1-4-5-4', rainyDay.id},
            3: {'loop-1-4-5-4'},
          },
          brightness: variant.brightness,
          textScale: variant.textScale,
        );
        expect(
          [for (final row in _rows(tester)) (row.title, row.subtitle)],
          [
            ('4-5-3 · Bridge idea', 'Yours · 0 songs'),
            ('1-4-6-5 · Rainy day', 'Yours · 2 songs'),
            ('1-5-6-4 · Axis progression', '1 song'),
            ('1-4-5-4', 'Common pop loop · 2 songs'),
          ],
        );
        expect(tester.takeException(), isNull);
        final before = titles(tester);
        await tester.ensureVisible(find.text(before[1]));
        await tester.pumpAndSettle();
        await tester.tap(find.text(before[1]));
        await tester.pumpAndSettle();
        expect(titles(tester), before);
        expect(find.textContaining('songs match', findRichText: true), findsOneWidget);
      });
    }

    testWidgets('one that is deleted without a tick goes at once, and comes back with Undo', (
      tester,
    ) async {
      final own = StreamController<List<OwnProgression>>()..add([rainyDay]);
      addTearDown(own.close);
      await openOver(
        tester,
        own,
        pages: const ProgressionPages(),
        songs: {
          1: {'axis', rainyDay.id},
        },
      );
      final before = titles(tester);
      expect(before, contains('1-4-6-5 · Rainy day'));
      // The songs still have it.
      own.add([]);
      await tester.pumpAndSettle();
      expect(titles(tester), [...before]..remove('1-4-6-5 · Rainy day'));
      own.add([rainyDay]);
      await tester.pumpAndSettle();
      expect(titles(tester), before);
    });

    testWidgets('what is ticked survives the page and the editor, and a new one shows', (
      tester,
    ) async {
      final own = StreamController<List<OwnProgression>>()..add([rainyDay]);
      addTearDown(own.close);
      final opened = <String>[];
      await openOver(
        tester,
        own,
        pages: ProgressionPages(
          openAll: (context) {
            opened.add('all');
            return pushPage(context);
          },
          openEditor: (context, {edited}) {
            opened.add(edited?.name ?? 'new');
            return pushPage(context);
          },
        ),
      );
      bool isTicked(String title) =>
          tester.widget<RuleValueRow>(find.widgetWithText(RuleValueRow, title)).isPicked;
      const turnaround = '1-6-2-5 · Turnaround';
      await tester.tap(find.widgetWithText(FilterChip, 'Chord progression is not'));
      await tester.tap(find.text(turnaround));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('About chord progressions'));
      await tester.pumpAndSettle();
      await goBack(tester);
      expect(isTicked(turnaround), isTrue);

      await tester.ensureVisible(find.text('Add your own progression'));
      await tester.tap(find.text('Add your own progression'));
      await tester.pumpAndSettle();
      own.add([bridge, rainyDay]);
      await goBack(tester);
      expect(titles(tester), [
        '4-5-3 · Bridge idea',
        '1-4-6-5 · Rainy day',
        '1-5-6-4 · Axis progression',
        turnaround,
      ]);
      expect(isTicked(turnaround), isTrue);
      final isNot = tester.widget<FilterChip>(
        find.widgetWithText(FilterChip, 'Chord progression is not'),
      );
      expect(isNot.selected, isTrue);

      // A ticked one that is deleted stays, so that it can be unticked; another one goes.
      await tester.ensureVisible(find.text('1-4-6-5 · Rainy day'));
      await tester.tap(find.text('1-4-6-5 · Rainy day'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Edit Rainy day'));
      await tester.pumpAndSettle();
      own.add([]);
      await goBack(tester);
      expect(titles(tester), ['1-5-6-4 · Axis progression', turnaround, 'Deleted progression']);
      expect(isTicked('Deleted progression'), isTrue);
      expect(opened, ['all', 'new', 'Rainy day']);
    });
  });

  testWidgets('the screen reader hears "flat 7"', (tester) async {
    await openSheet(tester, const {
      1: {'mixolydian'},
    });
    expect(find.text('1-♭7-4 · Mixolydian vamp'), findsOneWidget);
    expect(find.semantics.byLabel(RegExp('1, flat 7, 4, Mixolydian vamp')), findsOne);
    expect(find.semantics.byLabel(RegExp('♭')), findsNothing);
  });

  test('a rule in plain words for the screen reader', () {
    final wording = SmartWording(AppLocalizationsEn(), realKnownProgressions);
    const rule = SmartRule(
      field: SmartField.progression,
      op: SmartOp.isNot,
      values: ['mixolydian'],
    );
    const spoken = 'Chord progression is not 1, flat 7, 4, Mixolydian vamp';
    expect(wording.spoken.ruleText(rule), spoken);
    expect(wording.ruleSpan(rule).toPlainText(), spoken);
    expect(
      wording.ruleSpan(rule).toPlainText(includeSemanticsLabels: false),
      'Chord progression is not 1-♭7-4 · Mixolydian vamp',
    );
  });

  testWidgets('a name this app does not know can be unticked', (tester) async {
    await openSheet(tester, names, picked: ['fromANewerApp']);
    await tester.tap(find.text('Unknown progression'));
    await tester.pumpAndSettle();
    expect(find.text('Pick at least one to see how many songs match'), findsOneWidget);
  });

  testWidgets('an artist no song has any more shows with 0 songs and can be unticked', (
    tester,
  ) async {
    await _open(
      tester,
      const RuleSheet(
        rule: SmartRule(field: SmartField.artist, op: SmartOp.isAny, values: ['Old name']),
        isNew: false,
        otherRules: [],
      ),
      const {},
    );
    expect([for (final row in _rows(tester)) row.title], ['Artist', 'Old name']);
    expect(_rows(tester).last.subtitle, '0 songs');
    await tester.tap(find.text('Old name'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Artist').last); // The row, not the title.
    await tester.pumpAndSettle();
    expect([for (final row in _rows(tester)) row.title], ['Artist', 'Old name']);
    await tester.tap(find.text('Done'));
  });

  test('a rule with a style under both of its groups names it once', () {
    const rule = SmartRule(
      field: SmartField.style,
      op: SmartOp.isAny,
      values: ['Electronic---Disco', 'Funk / Soul---Disco', 'Pop---K-pop'],
    );
    expect(
      SmartWording(AppLocalizationsEn(), realKnownProgressions).ruleText(rule),
      'Style is Disco or K-pop',
    );
  });

  test('the rule in plain words', () {
    const rule = SmartRule(
      field: SmartField.progression,
      op: SmartOp.isAny,
      values: ['royalRoad', 'turnaround', 'fromANewerApp'],
    );
    expect(
      SmartWording(AppLocalizationsEn(), realKnownProgressions).ruleText(rule),
      'Chord progression is 4-5-3-6 · Royal road or 1-6-2-5 · Turnaround or Unknown progression',
    );
  });

  group('Add a rule', () {
    OptionRow row(WidgetTester tester) =>
        tester.widget(find.widgetWithText(OptionRow, 'Chord progression'));

    for (final (:name, :brightness, :textScale) in themeVariants) {
      testWidgets('its own group, between the AI tags and the files ($name)', (tester) async {
        await _open(
          tester,
          const AddRuleSheet(usedFields: {}),
          names,
          brightness: brightness,
          textScale: textScale,
          size: const Size(360, 800),
        );
        double top(String text) => tester.getTopLeft(find.text(text, skipOffstage: false)).dy;
        expect(top('From chords'), greaterThan(top('Language')));
        expect(top('Chord progression'), greaterThan(top('From chords')));
        expect(top('Your files and listening'), greaterThan(top('Chord progression')));
        expect(
          row(tester).subtitle,
          'Like 1-5-6-4 · Axis progression. Only your 3 songs with chords',
        );
        expect(row(tester).onTap, isNotNull);
        expect(
          find.descendant(
            of: find.widgetWithText(OptionRow, 'Chord progression'),
            matching: find.byType(ChordsIcon),
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('greyed with the reason while no song has chords, also when in use', (
      tester,
    ) async {
      await _open(tester, const AddRuleSheet(usedFields: {SmartField.progression}), const {});
      expect(row(tester).onTap, isNull);
      expect(
        row(tester).subtitle,
        'No songs have chords yet. Play a song and open Chords on Now playing. '
        'Once its chords are ready, you can use this rule.',
      );
      final opacity = find.ancestor(
        of: find.widgetWithText(OptionRow, 'Chord progression'),
        matching: find.byType(Opacity),
      );
      expect(tester.widget<Opacity>(opacity.first).opacity, 0.5);
    });
  });
}
