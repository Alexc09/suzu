import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/features/playlists/smart/length_range_picker.dart';
import 'package:music_player/features/playlists/smart/length_scale.dart';
import 'package:music_player/features/playlists/smart/rule_draft.dart';
import 'package:music_player/features/playlists/smart/rule_sheet.dart';
import 'package:music_player/features/playlists/smart/smart_wording.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import 'playlist_test_kit.dart';

/// The smart playlist rule "Length": its scale, its words and its slider. The made-up songs last
/// 3:00 to 3:04.
void main() {
  setUpAll(loadAppFonts);

  final scale = LengthScale(const SmartLengthTuning());
  const none = (shortest: null, longest: null);
  int placeOf(int seconds) => scale.stopSeconds.indexOf(seconds);

  SmartRule rule(SmartOp op, int number, [int? second]) =>
      SmartRule(field: SmartField.length, op: op, number: number, secondNumber: second);

  group('scale', () {
    test('fine steps to 10 minutes, coarse ones to an hour, then no limit', () {
      expect(scale.stopSeconds.take(3), [0, 15, 30]);
      expect(scale.stopSeconds.skip(39).take(4), [585, 600, 900, 1200]);
      expect(scale.stopSeconds.last, 3600);
      expect(scale.placesOf(none), (low: 0, high: scale.stopSeconds.length));
    });

    test('the handles never meet or cross', () {
      final both = (shortest: 180, longest: 300);
      expect(scale.moved(both, low: placeOf(300), high: placeOf(300)), (
        shortest: 285,
        longest: 300,
      ));
      expect(scale.moved(both, low: placeOf(180), high: placeOf(180)), (
        shortest: 180,
        longest: 195,
      ));
      expect(scale.moved(none, low: scale.noUpperLimit, high: scale.noUpperLimit), (
        shortest: 3600,
        longest: null,
      ));
      expect(scale.moved(none, low: 0, high: 0), (shortest: null, longest: 15));
    });

    test('a limit between two stops stays exact until its own handle moves', () {
      const saved = (shortest: 200, longest: 7200);
      final places = scale.placesOf(saved);
      expect(places, (low: placeOf(195), high: placeOf(3600)));
      expect(scale.moved(saved, low: places.low, high: placeOf(300)), (
        shortest: 200,
        longest: 300,
      ));
      expect(scale.placesOf((shortest: 2, longest: 3)), (low: 1, high: 1));
    });
  });

  test('the handles pick the operator; without a limit the rule is not finished', () {
    final start = SmartRuleDraft.of(SmartRule.start(SmartField.length));
    expect(start.rule.isReady, isFalse);
    final longer = start.withLengthLimits((shortest: 180, longest: null));
    expect(longer.rule, rule(SmartOp.longerThan, 180));
    final both = longer.withLengthLimits((shortest: 180, longest: 300));
    expect(both.rule, rule(SmartOp.between, 180, 300));
    final shorter = both.withLengthLimits((shortest: null, longest: 300));
    expect(shorter.rule, rule(SmartOp.shorterThan, 300));
    for (final draft in [longer, both, shorter]) {
      expect(SmartRuleDraft.of(draft.rule).withLengthLimits(draft.lengthLimits), draft);
    }
    expect(shorter.withLengthLimits(none).rule.isReady, isFalse);
  });

  test('words, on screen and for the screen reader', () {
    final wording = SmartWording(AppLocalizationsEn(), const []);
    final rules = [
      rule(SmartOp.longerThan, 180),
      rule(SmartOp.shorterThan, 3900),
      rule(SmartOp.between, 180, 315),
    ];
    expect(
      wording.rulesText(rules),
      'Longer than 3:00 · Shorter than 1:05:00 · Length 3:00 to 5:15',
    );
    expect(
      wording.spoken.rulesText(rules),
      'Longer than 3 minutes · Shorter than 1 hour 5 minutes · '
      'Length 3 minutes to 5 minutes 15 seconds',
    );
    for (final r in rules) {
      expect(wording.ruleSpan(r).toPlainText(includeSemanticsLabels: false), wording.ruleText(r));
      expect(wording.ruleSpan(r).toPlainText(), wording.spoken.ruleText(r));
    }
  });

  group('sheet', () {
    late AppDatabase db;
    SmartRule? result;

    Future<void> open(
      WidgetTester tester,
      SmartRule rule, {
      double textScale = 1,
      Brightness brightness = Brightness.light,
    }) async {
      usePhoneWindow(tester);
      result = null;
      db = (await tester.runAsync(seededDatabase))!.$1;
      await tester.pumpWidget(
        pageApp(
          db,
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await showRuleSheet(
                context,
                rule: rule,
                isNew: true,
                otherRules: const [],
              ),
              child: const Text('open'),
            ),
          ),
          textScale: textScale,
          brightness: brightness,
          overrides: [libraryServiceProvider.overrideWithValue(FakeLibraryService())],
        ),
      );
      await tester.tap(find.text('open'));
      for (var i = 0; i < 8; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    final slider = find.byType(RangeSlider);
    final addRule = find.widgetWithText(PillButton, 'Add rule');
    bool canAdd(WidgetTester tester) => tester.widget<PillButton>(addRule).onPressed != null;

    /// Drags the handle at [from] of the way along to [to].
    Future<TestGesture> drag(WidgetTester tester, double from, double to) async {
      // The line starts and ends 14 inside the slider, so the drops have room.
      final box = const EdgeInsets.symmetric(horizontal: 14).deflateRect(tester.getRect(slider));
      Offset at(double share) => Offset(box.left + box.width * share, box.center.dy);
      final gesture = await tester.startGesture(at(from));
      await gesture.moveTo(at((from + to) / 2));
      await tester.pump();
      await gesture.moveTo(at(to));
      await tester.pump();
      return gesture;
    }

    double shareOf(int seconds) => placeOf(seconds) / scale.noUpperLimit;

    testWidgets('nothing picked at first; the words and the count change while dragging', (
      tester,
    ) async {
      await open(tester, SmartRule.start(SmartField.length));
      expect(find.text('Any length'), findsOneWidget);
      expect(find.text('Move a handle to see how many songs match'), findsOneWidget);
      expect(find.byType(FilterChip), findsNothing);
      expect(canAdd(tester), isFalse);
      expect(tester.getSize(slider).height, greaterThanOrEqualTo(48));

      final left = await drag(tester, 0, shareOf(180));
      expect(find.text('Longer than 3:00'), findsOneWidget, reason: 'the finger is still down');
      expect(find.textContaining('4 songs match', findRichText: true), findsOneWidget);
      await left.up();
      await tester.pumpAndSettle();
      final right = await drag(tester, 1, shareOf(300));
      expect(find.text('3:00 to 5:00'), findsOneWidget);
      expect(find.textContaining('5 songs match', findRichText: true), findsOneWidget);
      await right.up();
      await tester.pumpAndSettle();
      await (await drag(tester, shareOf(180), 0)).up();
      await tester.pumpAndSettle();
      expect(find.text('Shorter than 5:00'), findsOneWidget);
      await tester.tap(addRule);
      await tester.pumpAndSettle();
      expect(result, rule(SmartOp.shorterThan, 300));
      await closeDatabase(tester, db);
    });

    testWidgets('a saved rule opens as it is; both handles at the ends turn the button grey', (
      tester,
    ) async {
      await open(tester, rule(SmartOp.longerThan, 180));
      expect(find.text('Longer than 3:00'), findsOneWidget);
      expect(canAdd(tester), isTrue);
      await (await drag(tester, shareOf(180), 0)).up();
      await tester.pumpAndSettle();
      expect(find.text('Any length'), findsOneWidget);
      expect(canAdd(tester), isFalse);
      await closeDatabase(tester, db);
    });

    testWidgets('the screen reader hears times and moves a handle by one step', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester, rule(SmartOp.longerThan, 180));
      final handles = <SemanticsNode>[];
      void visit(SemanticsNode node) {
        if (node.getSemanticsData().hasAction(SemanticsAction.increase) ||
            node.getSemanticsData().hasAction(SemanticsAction.decrease)) {
          handles.add(node);
        }
        node.visitChildren((child) {
          visit(child);
          return true;
        });
      }

      visit(tester.getSemantics(slider));
      expect([for (final h in handles) h.value], ['3 minutes', 'No longest length']);
      handles.first.owner!.performAction(handles.first.id, SemanticsAction.increase);
      await tester.pump();
      expect(find.text('Longer than 3:15'), findsOneWidget);
      semantics.dispose();
      await closeDatabase(tester, db);
    });

    testWidgets('right to left: the shortest length is on the right', (tester) async {
      usePhoneWindow(tester);
      db = (await tester.runAsync(seededDatabase))!.$1;
      var draft = SmartRuleDraft.of(SmartRule.start(SmartField.length));
      await tester.pumpWidget(
        pageApp(
          db,
          Directionality(
            textDirection: TextDirection.rtl,
            child: StatefulBuilder(
              builder: (context, setState) => LengthRangePicker(
                draft: draft,
                onChanged: (next) => setState(() => draft = next),
              ),
            ),
          ),
        ),
      );
      await (await drag(tester, 1, 1 - shareOf(180))).up();
      await tester.pumpAndSettle();
      expect(draft.rule, rule(SmartOp.longerThan, 180));
      expect(
        tester.getCenter(find.text('0:00')).dx,
        greaterThan(tester.getCenter(find.text('1:00:00+')).dx),
      );
      await closeDatabase(tester, db);
    });

    for (final brightness in Brightness.values) {
      testWidgets('fits at 200% text (${brightness.name})', (tester) async {
        await open(tester, rule(SmartOp.between, 180, 300), textScale: 2, brightness: brightness);
        expect(tester.takeException(), isNull);
        expect(find.text('3:00 to 5:00'), findsOneWidget);
        expect(find.text('1:00:00+'), findsOneWidget);
        await closeDatabase(tester, db);
      });
    }
  });
}
