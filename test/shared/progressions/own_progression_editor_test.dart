import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/widgets/chord_sign.dart';
import 'package:music_player/core/widgets/chord_sign_text.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/chords/library_progressions.dart';
import 'package:music_player/data/chords/own_progression.dart';
import 'package:music_player/shared/progressions/chord_progressions_page.dart';
import 'package:music_player/shared/progressions/open_progressions.dart';
import 'package:music_player/shared/progressions/own_progression_editor_page.dart';

import '../../core/ui_test_kit.dart';
import 'progressions_page_kit.dart';

const _darkLoop = [OwnStep(1), OwnStep(7, accidental: -1), OwnStep(6, accidental: -1), OwnStep(5)];

void main() {
  late FakeOwnProgressions own;
  late FakeSongCounter counter;

  setUpAll(loadAppFonts);
  setUp(() {
    own = FakeOwnProgressions();
    counter = FakeSongCounter();
  });

  /// The page "Chord progressions" is below the editor.
  Future<void> open(
    WidgetTester tester, {
    OwnProgression? edited,
    LibraryProgressions? library,
    Size size = phoneSize,
    Brightness brightness = Brightness.light,
    double textScale = 1,
    TextDirection? textDirection,
  }) async {
    usePhoneWindow(tester, size: size);
    if (edited != null) own.all = [edited, ...own.all];
    await tester.pumpWidget(
      progressionsApp(
        const ChordProgressionsPage(),
        own: own,
        counter: counter,
        library: library,
        brightness: brightness,
        textScale: textScale,
        textDirection: textDirection,
      ),
    );
    await tester.pumpAndSettle();
    openOwnProgressionEditor(
      tester.element(find.byType(ChordProgressionsPage)),
      edited: edited,
    ).ignore();
    await tester.pumpAndSettle();
  }

  Future<void> tapShown(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await pumpMessage(tester);
  }

  Finder sign(ChordSign sign) => find.descendant(
    of: find.byType(GlassChoice<int>),
    matching: find.byWidgetPredicate((widget) => widget is ChordSignDrawing && widget.sign == sign),
  );
  Finder key(int number) => find.bySemanticsLabel('$number');
  Future<void> type(WidgetTester tester, String numbers) async {
    for (final number in numbers.split('-')) {
      await tapShown(tester, key(int.parse(number)));
    }
  }

  Future<void> name(WidgetTester tester, String name) async {
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), name);
    await tester.pumpAndSettle();
  }

  PillButton button(WidgetTester tester, String label) =>
      tester.widget(find.widgetWithText(PillButton, label));
  bool canSave(WidgetTester tester) => button(tester, 'Save').onPressed != null;

  testWidgets('from nothing to a saved progression', (tester) async {
    await open(tester);
    expect(find.text('New progression'), findsOneWidget);
    expect(find.text('Your loop shows here'), findsOneWidget);
    expect(
      find.text('Tap the numbers to build the loop. A loop has 3 to 8 steps.'),
      findsOneWidget,
    );
    expect(find.text('Delete progression'), findsNothing);
    await type(tester, '1-2');
    expect(find.text('Add 1 more step. A loop has 3 to 8.'), findsOneWidget);
    expect(counter.asked, isEmpty);
    await type(tester, '3');
    expect(find.text('Give it a name to save it.'), findsOneWidget);
    expect(canSave(tester), isFalse);
    await name(tester, '   ');
    expect(canSave(tester), isFalse);
    await name(tester, ' Slow evening ');
    expect(canSave(tester), isTrue);
    expect(find.text('Counting your songs with this loop…'), findsOneWidget);
    counter.asked.single.answer(8);
    await tester.pumpAndSettle();
    expect(find.text('8 of your songs repeat this loop.'), findsOneWidget);
    await tapShown(tester, find.text('Save'));
    expect(find.byType(OwnProgressionEditorPage), findsNothing);
    expect(find.text('Saved “Slow evening”'), findsOneWidget);
    expect(own.all.single.name, 'Slow evening');
    expect(own.all.single.steps, const [OwnStep(1), OwnStep(2), OwnStep(3)]);
    expect(find.text('Slow evening'), findsOneWidget);
  });

  testWidgets('each tap cancels the count before; an old answer never shows', (tester) async {
    await open(tester);
    await name(tester, 'Slow evening');
    await type(tester, '1-2-3');
    await type(tester, '6');
    expect(counter.asked, hasLength(2));
    expect(counter.asked.first.isCancelled(), isTrue);
    expect(counter.asked.last.isCancelled(), isFalse);
    counter.asked.last.answer(1);
    await tester.pumpAndSettle();
    counter.asked.first.answer(9);
    await tester.pumpAndSettle();
    expect(find.text('1 of your songs repeats this loop.'), findsOneWidget);
  });

  testWidgets('leaving cancels the count', (tester) async {
    await open(tester, edited: ownOf('Dark corner', _darkLoop));
    expect(counter.asked.single.replacesId, 'own-1');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(OwnProgressionEditorPage), findsNothing);
    expect(counter.asked.single.isCancelled(), isTrue);
    counter.asked.single.answer(3);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('while songs wait, no number is final', (tester) async {
    await open(tester, edited: ownOf('Dark corner', _darkLoop), library: libraryOf({}, waiting: 2));
    counter.asked.single.answer(0);
    await tester.pumpAndSettle();
    expect(find.textContaining('None of your songs'), findsNothing);
    expect(find.textContaining('Suzu is still working out'), findsOneWidget);
  });

  testWidgets('a count that fails still lets the user save', (tester) async {
    await open(tester);
    await name(tester, 'Slow evening');
    await type(tester, '1-2-3');
    counter.asked.single.fail();
    await tester.pumpAndSettle();
    expect(
      find.text('Suzu looks for this loop in every song whose chords are analysed.'),
      findsOneWidget,
    );
    expect(canSave(tester), isTrue);
  });

  testWidgets('a loop with a usual name, from any start, is refused', (tester) async {
    await open(tester);
    await name(tester, 'Mine');
    await type(tester, '6-4-1-5');
    expect(
      find.text(
        'This is the Axis progression. Suzu already knows it, so songs with it show under that name.',
      ),
      findsOneWidget,
    );
    expect(canSave(tester), isFalse);
    expect(counter.asked.last.isCancelled(), isTrue);
  });

  testWidgets('for 12-bar blues it says that the lengths count too', (tester) async {
    await open(tester);
    await type(tester, '1-4-1-5-4');
    expect(
      find.text(
        'These are the chords of the 12-bar blues, which Suzu already knows. Songs show under '
        'that name when each chord also lasts as long as in the 12-bar blues.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('one the user has already is refused', (tester) async {
    own.all = [ownOf('Dark corner', _darkLoop)];
    await open(tester);
    await type(tester, '5-1-7');
    await tapShown(tester, sign(ChordSign.flat));
    await type(tester, '6');
    await tapShown(tester, sign(ChordSign.flat));
    expect(find.text('You already have this loop: Dark corner.'), findsOneWidget);
  });

  testWidgets('repeated steps count once, and it says so', (tester) async {
    await open(tester);
    await type(tester, '1-1-5');
    expect(
      find.text('Add 1 more step. A loop has 3 to 8. Repeated steps count only once.'),
      findsOneWidget,
    );
  });

  testWidgets('the picked step is changed and removed; 8 steps is the most', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester);
    expect(find.text('Tap a step above to make it flat, sharp, major or minor.'), findsOneWidget);
    await type(tester, '1-6-3-2-1-6-3-2');
    expect(find.text('8 steps is the most.'), findsOneWidget);
    expect(
      tester.getSemantics(key(4)),
      isSemantics(label: '4', isButton: true, hasEnabledState: true, isEnabled: false),
    );
    await tapShown(tester, find.bySemanticsLabel('Step 2, 6'));
    expect(find.text('Step 2'), findsOneWidget);
    await tapShown(tester, find.text('Minor'));
    expect(
      tester.getSemantics(find.bySemanticsLabel('Step 2, 6 minor')),
      isSemantics(isSelected: true, isButton: true, hasTapAction: true),
    );
    expect(find.text('6m'), findsOneWidget);
    await tapShown(tester, sign(ChordSign.sharp));
    expect(find.bySemanticsLabel('Step 2, sharp 6 minor'), findsOneWidget);
    expect(find.bySemanticsLabel('Flat'), findsOneWidget);
    await tapShown(tester, find.bySemanticsLabel('Remove step 2'));
    expect(find.bySemanticsLabel('Step 2, 3'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Step 8')), findsNothing);
    handle.dispose();
  });

  testWidgets('a change keeps the id', (tester) async {
    await open(tester, edited: ownOf('Dark corner', _darkLoop));
    expect(find.text('Edit progression'), findsOneWidget);
    expect(find.text('Dark corner'), findsWidgets);
    await name(tester, 'Darker corner');
    await tapShown(tester, find.text('Save changes'));
    expect(find.text('Saved changes to “Darker corner”'), findsOneWidget);
    expect(own.all.single, ownOf('Darker corner', _darkLoop));
  });

  testWidgets('Undo of a change, also with the page closed', (tester) async {
    final corner = ownOf('Dark corner', _darkLoop);
    await open(tester, edited: corner);
    await name(tester, 'Darker corner');
    await type(tester, '2');
    await tapShown(tester, find.text('Save changes'));
    expect(own.all.single.name, 'Darker corner');
    expect(own.all.single.steps, [..._darkLoop, const OwnStep(2)]);
    await tester.pumpWidget(progressionsApp(const Scaffold(), own: own, counter: counter));
    await pumpMessage(tester);
    expect(find.byType(ChordProgressionsPage), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(own.all, [corner]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saved without a change: no Undo', (tester) async {
    await open(tester, edited: ownOf('Dark corner', _darkLoop));
    await tapShown(tester, find.text('Save changes'));
    expect(find.text('Saved changes to “Dark corner”'), findsOneWidget);
    expect(find.text('Undo'), findsNothing);
  });

  for (final (clash, message) in [
    ('dark corner', 'Couldn’t undo. Another progression is called “Dark corner” now.'),
    ('Rainy day', 'Couldn’t undo. “Rainy day” has the old numbers now.'),
  ]) {
    for (final isPageOpen in [true, false]) {
      testWidgets('Undo that clashes with "$clash" says so, page open: $isPageOpen', (
        tester,
      ) async {
        await open(tester, edited: ownOf('Dark corner', _darkLoop));
        await name(tester, 'Darker corner');
        await tapShown(tester, find.text('Save changes'));
        if (!isPageOpen) {
          await tester.pumpWidget(progressionsApp(const Scaffold(), own: own, counter: counter));
          await pumpMessage(tester);
        }
        own.clashAtUndo = ownOf(clash, _darkLoop, day: 2);
        await tester.tap(find.text('Undo'));
        await pumpMessage(tester);
        expect(find.text(message), findsOneWidget);
        expect(own.all.single.name, 'Darker corner');
      });
    }
  }

  testWidgets('delete, and Undo', (tester) async {
    final corner = ownOf('Dark corner', _darkLoop);
    await open(tester, edited: corner);
    await tapShown(tester, find.text('Delete progression'));
    expect(find.byType(OwnProgressionEditorPage), findsNothing);
    expect(own.all, isEmpty);
    expect(find.text('Deleted “Dark corner”'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(own.all, [corner]);
  });

  testWidgets('when saving fails, the page stays and says so', (tester) async {
    await open(tester, edited: ownOf('Dark corner', _darkLoop));
    own.fails = true;
    await tapShown(tester, find.text('Save changes'));
    expect(find.text('Couldn’t save “Dark corner”. Try again.'), findsOneWidget);
    expect(button(tester, 'Save changes').onPressed, isNotNull);
    await tapShown(tester, find.text('Delete progression'));
    expect(find.text('Couldn’t delete “Dark corner”. Try again.'), findsOneWidget);
  });

  testWidgets('Back asks only when something would be lost', (tester) async {
    await open(tester);
    await type(tester, '1');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Discard your changes?'), findsOneWidget);
    expect(find.text('The progression is not saved yet.'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.byType(OwnProgressionEditorPage), findsOneWidget);
    await tapShown(tester, find.bySemanticsLabel('Remove step 1'));
    await type(tester, '2');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(OwnProgressionEditorPage), findsNothing);
    expect(own.all, isEmpty);
  });

  for (final button in ['Save changes', 'Delete progression']) {
    testWidgets('$button and Back at the same moment: the page closes', (tester) async {
      await open(tester, edited: ownOf('Dark corner', _darkLoop));
      await name(tester, 'Darker corner');
      final done = own.pause = Completer<void>();
      await tester.ensureVisible(find.text(button));
      await tester.pumpAndSettle();
      // Back is handled before the page knows of the tap.
      final page = tester.state<NavigatorState>(find.byType(Navigator).first);
      final tapped = tester.widget<Widget>(
        find.ancestor(of: find.text(button), matching: find.bySubtype<ButtonStyleButton>()).first,
      );
      page.maybePop().ignore();
      (tapped as ButtonStyleButton).onPressed!();
      await tester.pumpAndSettle();
      expect(find.text('Discard your changes?'), findsOneWidget);
      done.complete();
      await tester.pumpAndSettle();
      expect(find.text('Discard your changes?'), findsNothing);
      expect(find.byType(OwnProgressionEditorPage), findsNothing);
      expect(
        own.all.map((own) => own.name),
        button == 'Save changes' ? ['Darker corner'] : isEmpty,
      );
    });
  }

  testWidgets('Back with changes to a saved one speaks of the changes', (tester) async {
    await open(tester, edited: ownOf('Dark corner', _darkLoop));
    await name(tester, 'Darker corner');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Your changes are not saved yet.'), findsOneWidget);
    expect(find.text('The progression is not saved yet.'), findsNothing);
  });

  testWidgets('the signs to pick are drawn as high as the words beside them', (tester) async {
    await open(tester, edited: ownOf('Dark corner', _darkLoop));
    await tapShown(tester, find.bySemanticsLabel(RegExp('^Step 2')).first);
    final signs = find.descendant(
      of: find.byType(GlassChoice<int>),
      matching: find.byType(ChordSignDrawing),
    );
    expect(
      [for (final sign in tester.widgetList<ChordSignDrawing>(signs)) sign.sign],
      [ChordSign.flat, ChordSign.natural, ChordSign.sharp],
    );
    final row = tester.getRect(find.byType(GlassChoice<int>));
    for (final sign in signs.evaluate()) {
      final box = tester.getRect(find.byWidget(sign.widget));
      expect(box.height, 14);
      expect(box.center.dy, closeTo(row.center.dy, 0.01));
    }
  });

  testWidgets('the keyboard covers neither the name nor Save; a key of the pad closes it', (
    tester,
  ) async {
    await open(tester, size: const Size(360, 640));
    await type(tester, '1-2-3');
    await tester.ensureVisible(find.byType(TextField));
    await tester.tap(find.byType(TextField));
    await tester.pump();
    const keyboard = 300.0;
    tester.view.viewInsets = const FakeViewPadding(bottom: keyboard * 2);
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(find.byType(TextField)).dy, lessThan(640 - keyboard));
    await tester.enterText(find.byType(TextField), 'Slow evening');
    await tester.scrollUntilVisible(
      find.text('Save'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(find.text('Save')).dy, lessThan(640 - keyboard));
    expect(find.text('Save').hitTestable(), findsOneWidget);
    final focus = tester.widget<TextField>(find.byType(TextField, skipOffstage: false)).focusNode!;
    expect(focus.hasFocus, isTrue);
    // Below the page's bar.
    await Scrollable.ensureVisible(tester.element(key(6)), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(key(6));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Step 4, 6'), findsOneWidget);
    expect(focus.hasFocus, isFalse);
  });

  testWidgets('a message after saving shows over the sheet it was opened from', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      progressionsApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              useRootNavigator: true,
              builder: (context) => TextButton(
                onPressed: () =>
                    openOwnProgressionEditor(context, edited: ownOf('Dark corner', _darkLoop)),
                child: const Text('In the sheet'),
              ),
            ),
            child: const Text('Open the sheet'),
          ),
        ),
        own: own..all = [ownOf('Dark corner', _darkLoop)],
        counter: counter,
      ),
    );
    await tester.tap(find.text('Open the sheet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('In the sheet'));
    await pumpMessage(tester);
    await tapShown(tester, find.text('Delete progression'));
    expect(find.text('In the sheet'), findsOneWidget);
    expect(find.text('Undo').hitTestable(), findsOneWidget);
    Navigator.of(tester.element(find.text('In the sheet'))).pop();
    await pumpMessage(tester);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(own.all, hasLength(1));
  });

  testWidgets('right to left keeps the loop and the pad from left to right', (tester) async {
    await open(tester, textDirection: TextDirection.rtl, edited: ownOf('Dark corner', _darkLoop));
    final first = tester.getCenter(find.bySemanticsLabel(RegExp('^Step 1,')));
    final second = tester.getCenter(find.bySemanticsLabel(RegExp('^Step 2,')));
    expect(first.dx, lessThan(second.dx));
    expect(tester.getCenter(key(1)).dx, lessThan(tester.getCenter(key(2)).dx));
  });

  for (final (name, brightness, size, scale, direction) in [
    ('light', Brightness.light, phoneSize, 1.0, TextDirection.ltr),
    ('dark', Brightness.dark, phoneSize, 1.0, TextDirection.ltr),
    ('360', Brightness.light, const Size(360, 780), 1.0, TextDirection.ltr),
    ('200', Brightness.light, const Size(360, 1700), 2.0, TextDirection.ltr),
    ('rtl', Brightness.light, phoneSize, 1.0, TextDirection.rtl),
    ('landscape', Brightness.light, const Size(891, 411), 1.0, TextDirection.ltr),
  ]) {
    testWidgets('looks: $name', (tester) async {
      Future<void> look(OwnProgression? edited, String picture, {int? songs}) async {
        own.all = [];
        counter.asked.clear();
        await open(
          tester,
          edited: edited,
          size: size,
          brightness: brightness,
          textScale: scale,
          textDirection: direction,
        );
        if (songs != null) counter.asked.last.answer(songs);
        await tester.pumpAndSettle();
        await savePicture(tester, 'editor-$picture-$name');
        expect(tester.takeException(), isNull);
        await expectAccessibleTapTargets(tester);
        await tester.pumpWidget(const SizedBox());
      }

      await look(null, 'empty');
      await look(ownOf('Dark corner', _darkLoop), 'ready', songs: 3);
      await look(
        ownOf('Mine', const [OwnStep(1), OwnStep(5), OwnStep(6, isMinor: true), OwnStep(4)]),
        'known',
      );
      await look(
        ownOf('Long one', const [
          OwnStep(1), OwnStep(3, accidental: -1), OwnStep(4), OwnStep(2), //
          OwnStep(6), OwnStep(5, accidental: 1), OwnStep(3), OwnStep(7),
        ]),
        'full',
        songs: 0,
      );
    });
  }
}
