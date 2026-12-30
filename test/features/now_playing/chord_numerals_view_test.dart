import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/settings_group.dart';
import 'package:music_player/data/chords/chords_settings.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/features/now_playing/chords/chord_band.dart';
import 'package:music_player/features/now_playing/chords/chord_beat_box.dart';
import 'package:music_player/features/now_playing/chords/chord_name_text.dart';
import 'package:music_player/features/now_playing/chords/chord_numeral_text.dart';
import 'package:music_player/features/now_playing/chords/chord_table.dart';
import 'package:music_player/features/now_playing/chords/chords_view_sheet.dart';
import 'package:music_player/features/now_playing/chords/next_chord_count.dart';
import 'package:music_player/platform/models.dart' show SongChords;

import '../../core/ui_test_kit.dart';
import 'chords_test_kit.dart';

/// Short and very long names and numerals, a part without a chord, and a slow end.
final SongChords _longNames = madeUpChords([
  (5, '', 4),
  (3, 'M7(9,#11,13)', 4),
  (null, '', 4),
  (6, '7(9,#11,b13)', 1),
  (11, 'augM7(#9)', 1),
  (2, 'm7-5(b9)', 2),
  (0, '7', 4),
  (5, '', 380),
]);

void main() {
  setUpAll(loadAppFonts);

  const table = {'chords.isOverview': true, 'chords.overview': 'table'};
  const numbered = {...table, 'chords.showsNumbers': true};

  /// The numeral of one place, with its signs, as the numerals say it.
  List<String> numeralsIn(WidgetTester tester, Finder place) => [
    for (final each in tester.widgetList<NumberedName>(
      find.descendant(of: place, matching: find.byType(NumberedName)),
    ))
      each.chords.numeralOf(each.item)?.text ?? '',
  ];
  Finder box(int beat) =>
      find.byWidgetPredicate((widget) => widget is ChordBeatBox && widget.box == beat);

  /// What is drawn under a name; a sign counts as one letter.
  String drawnUnderName(WidgetTester tester, Finder place) {
    final texts = tester
        .widgetList<RichText>(find.descendant(of: place, matching: find.byType(RichText)))
        .toList();
    return texts.last.text.toPlainText();
  }

  testWidgets('the switch is under Overview, for the table only; off at first, and saved', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, saved: table);
    expect(numeralsIn(tester, find.byType(ChordTable)), everyElement(isEmpty));
    final bandBefore = tester.getSize(find.byType(ChordBand));
    showChordsViewSheet(tester.element(find.byType(ChordTable))).ignore();
    await kit.settle();
    final row = find.widgetWithText(SettingsSwitchRow, 'Show numbers');
    expect(tester.widget<SettingsSwitchRow>(row).value, isFalse);
    await tester.tap(row);
    await kit.settle();
    expect(kit.settings.showsNumbers, isTrue);
    expect(numeralsIn(tester, find.byType(ChordTable)), contains('IVmaj7'));
    final store = kit.container.read(keyValueSettingsProvider);
    expect((await store.readAll())['chords.showsNumbers'], isTrue);
    await tester.tap(find.text('Big letters'));
    await kit.settle();
    expect(row, findsNothing);
    await tester.tap(find.text('Table'));
    await kit.settle();
    await tester.tap(row);
    await kit.settle();
    expect(kit.settings.showsNumbers, isFalse);
    expect((await store.readAll())['chords.showsNumbers'], isFalse);
    expect(tester.getSize(find.byType(ChordBand)), bandBefore);
    await tester.tap(find.text('Shapes'));
    await kit.settle();
    expect(row, findsNothing);
    await kit.close();
  });

  testWidgets('a saved switch is read, also by the settings store', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, saved: numbered);
    expect((await kit.container.read(chordsSettingsStoreProvider).read()).showsNumbers, isTrue);
    expect(kit.settings, isNot(kit.settings.copyWith(showsNumbers: false)));
    await kit.close();
  });

  testWidgets('a major key: under the names in the boxes and in the band', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    // B♭maj7 plays, G m7 is next.
    await kit.open(chords: usualChords, positionMs: 4100, saved: numbered);
    expect(numeralsIn(tester, find.byType(ChordBand)), ['IVmaj7', 'ii7']);
    expect(numeralsIn(tester, box(8)), ['IVmaj7']);
    expect(drawnUnderName(tester, box(8)), 'IVmaj7');
    // Boxes without a name have no numeral.
    expect(numeralsIn(tester, box(9)), isEmpty);
    final name = tester.getRect(find.descendant(of: box(8), matching: find.byType(ChordNameText)));
    final numeral = tester.getRect(
      find.descendant(of: box(8), matching: find.byType(RichText)).last,
    );
    expect(numeral.top, greaterThanOrEqualTo(name.bottom - 0.01));
    expect(numeral.left, closeTo(name.left, 0.01));
    expect(numeral.height, lessThan(name.height * 0.6));
    await kit.close();
  });

  testWidgets('C minor: C is i, E♭ is III, and Pitch changes no numeral', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(
      chords: madeUpChords(
        [(0, 'm', 4), (3, '', 4), (2, 'm7-5', 4), (7, '7', 4), (9, '', 380)],
        keyPitchClass: 0,
        isMinorKey: true,
      ),
      saved: numbered,
    );
    List<String> shown() => numeralsIn(tester, find.byType(ChordTable)).take(4).toList();
    expect(shown(), ['i', 'III', 'ii7♭5', 'V7']);
    expect(numeralsIn(tester, box(16)), ['♯VI']);
    kit.container.read(speedPitchProvider.notifier).setPitch(2);
    await kit.settle();
    final first = tester.widget<ChordNameText>(
      find.descendant(of: box(0), matching: find.byType(ChordNameText)),
    );
    expect(first.name, (root: 'D', rest: 'm'));
    expect(shown(), ['i', 'III', 'ii7♭5', 'V7']);
    await kit.close();
  });

  testWidgets('they count from the key that Song info shows', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, positionMs: 4100, keyTag: 'Bb major', saved: numbered);
    expect(numeralsIn(tester, find.byType(ChordBand)), ['Imaj7', 'vi7']);
    await kit.close();
  });

  testWidgets('a song without a key looks as with the switch off', (tester) async {
    usePhoneWindow(tester);
    final chords = SongChords(
      model: usualChords.model,
      beats: usualChords.beats,
      chords: usualChords.chords,
    );
    final kit = ChordsKit(tester);
    await kit.open(chords: chords, positionMs: 4100, saved: numbered);
    expect(find.byType(ChordTable), findsOneWidget);
    expect(numeralsIn(tester, find.byType(ChordTable)), everyElement(isEmpty));
    expect(tester.getSize(find.byType(ChordBand)).height, 76);
    expect(tester.takeException(), isNull);
    await kit.close();
  });

  testWidgets('the table under Shapes and Big letters have none', (tester) async {
    usePhoneWindow(tester);
    for (final other in [
      {'chords.style': 'table', 'chords.showsNumbers': true},
      {...numbered, 'chords.overview': 'bigLetters'},
    ]) {
      final kit = ChordsKit(tester);
      await kit.open(chords: usualChords, positionMs: 4100, saved: other);
      expect(numeralsIn(tester, find.byType(Scaffold)), everyElement(isEmpty));
      await kit.close();
    }
  });

  testWidgets('the screen reader says the number after the name', (tester) async {
    final semantics = tester.ensureSemantics();
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: madeUpChords([(5, '', 4), (3, '7', 4), (5, '', 380)]), saved: numbered);
    expect(
      find.bySemanticsLabel('E flat seven, number flat 7, 4 beats, at 0:02. Jump there'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Next: E flat seven, number flat 7, at 0:02. Jump there'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('F major, number 1. Next: E flat seven, number flat 7'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('number 1'), findsOneWidget);
    await kit.close();
    semantics.dispose();
  });

  for (final (size, textScale) in const [
    (Size(384, 823), 1.0),
    (Size(360, 720), 1.0),
    (Size(320, 640), 1.0),
    (Size(384, 823), 2.0),
    (Size(320, 640), 2.0),
    (Size(891, 411), 1.0),
    (Size(780, 360), 1.0),
    (Size(780, 360), 2.0),
  ]) {
    testWidgets('nothing moves from chord to chord, ${size.width} x ${size.height}, '
        'text $textScale', (tester) async {
      usePhoneWindow(tester, size: size);
      final kit = ChordsKit(tester);
      await kit.open(chords: _longNames, textScale: textScale, opensChords: false, saved: numbered);
      await tester.ensureVisible(find.text('Chords'));
      await tester.pump();
      await tester.tap(find.text('Chords'));
      await kit.settle();
      Map<String, Rect> places() {
        final tableTop = tester.getTopLeft(find.byType(ChordTable));
        return {
          'band': tester.getRect(find.byType(ChordBand)),
          'table': tester.getRect(find.byType(ChordTable)),
          'next': tester.getRect(find.byType(NextChordCount)),
          'name now': tester.getRect(
            find.descendant(of: find.byType(ChordBand), matching: find.byType(NumberedName)).first,
          ),
          'name next': tester.getRect(
            find.descendant(of: find.byType(ChordBand), matching: find.byType(NumberedName)).last,
          ),
          'row': tester.getRect(find.byType(ChordBeatBox).first).shift(-tableTop),
        };
      }

      final before = places();
      // In the middle of every chord but the last, which has no next one.
      for (final positionMs in [1000, 3000, 5000, 6200, 6700, 7500, 9000]) {
        await kit.player.seekTo(positionMs);
        await kit.settle();
        final now = places();
        for (final part in ['band', 'table', 'name now', 'name next']) {
          expect(now[part], before[part], reason: '$part at $positionMs');
        }
        for (final each in tester.widgetList<ChordBeatBox>(find.byType(ChordBeatBox))) {
          final rect = tester.getRect(box(each.box));
          final reason = 'box ${each.box} at $positionMs';
          expect(rect.width, closeTo(before['row']!.width, 0.01), reason: reason);
          expect(rect.height, closeTo(before['row']!.height, 0.01), reason: reason);
        }
        for (final numbered in find.byType(NumberedName).evaluate()) {
          final place = tester.getRect(find.byWidget(numbered.widget));
          for (final text
              in find
                  .descendant(of: find.byWidget(numbered.widget), matching: find.byType(RichText))
                  .evaluate()) {
            final rect = tester.getRect(find.byWidget(text.widget));
            expect(rect.left, greaterThanOrEqualTo(place.left - 0.01));
            expect(rect.right, lessThanOrEqualTo(place.right + 0.01));
          }
        }
        expect(tester.takeException(), isNull);
      }
      await kit.close();
    });

    testWidgets('the sheet fits, ${size.width} x ${size.height}, text $textScale', (tester) async {
      usePhoneWindow(tester, size: size);
      final kit = ChordsKit(tester);
      await kit.open(chords: usualChords, textScale: textScale, opensChords: false, saved: table);
      showChordsViewSheet(tester.element(find.byType(Scaffold).first)).ignore();
      await kit.settle();
      await tester.ensureVisible(find.text('Show numbers'));
      await tester.pump();
      await expectAccessibleTapTargets(tester);
      expect(tester.takeException(), isNull);
      await kit.close();
    });
  }

  testWidgets('a long numeral in a narrow box leaves something out instead of getting tiny', (
    tester,
  ) async {
    for (final (size, drawn) in const [
      (Size(384, 823), '♭VIImaj13♯11'),
      (Size(823, 384), '♭VIImaj7'),
    ]) {
      usePhoneWindow(tester, size: size);
      final kit = ChordsKit(tester);
      await kit.open(chords: _longNames, opensChords: false, saved: numbered);
      await tester.ensureVisible(find.text('Chords'));
      await tester.pump();
      await tester.tap(find.text('Chords'));
      await kit.settle();
      expect(numeralsIn(tester, box(4)), ['♭VIImaj13♯11']);
      expect(
        drawnUnderName(tester, box(4)).replaceAll('\uFFFC', ''),
        drawn.replaceAll(RegExp('[♭♯]'), ''),
      );
      await kit.close();
    }
  });

  testWidgets('landscape: both names and numerals are in sight, also on a very low phone', (
    tester,
  ) async {
    for (final size in const [Size(891, 411), Size(780, 360)]) {
      usePhoneWindow(tester, size: size);
      final bars = FakeViewPadding(top: 28 * 2, bottom: 24 * 2);
      tester.view
        ..padding = bars
        ..viewPadding = bars;
      final kit = ChordsKit(tester);
      await kit.open(chords: usualChords, positionMs: 4100, opensChords: false, saved: numbered);
      await tester.ensureVisible(find.text('Chords'));
      await tester.pump();
      await tester.tap(find.text('Chords'));
      await kit.settle();
      final band = find.byType(ChordBand);
      final scroll = find.ancestor(of: band, matching: find.byType(Scrollable)).first;
      expect(
        tester.state<ScrollableState>(scroll).position.maxScrollExtent,
        0,
        reason: '$size: ${tester.getRect(band)} in ${tester.getRect(scroll)}',
      );
      await kit.close();
    }
  });
}
