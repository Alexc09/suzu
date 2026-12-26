import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/sound/autoeq_index.dart';
import 'package:music_player/data/sound/autoeq_loader.dart';
import 'package:music_player/features/sound/eq_curve_geometry.dart';
import 'package:music_player/features/sound/eq_curve_view.dart';
import 'package:music_player/features/sound/sound_level_slider.dart';
import 'package:music_player/features/sound/sound_page.dart';
import 'package:music_player/features/sound/sound_pills.dart';
import 'package:music_player/features/sound/sound_styles.dart';
import 'package:music_player/features/sound/sound_view_model.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/double_tap.dart';
import '../../core/ui_test_kit.dart';
import '../../data/sound/autoeq_fixture.dart';

/// Popular list of the made-up AutoEq database.
const _tuning = Tuning(sound: SoundTuning(autoEqPopularIds: ['o-hd-600', 'o-buds']));

/// The page's own up-and-down list (the output chips scroll sideways).
final _page = find.byWidgetPredicate(
  (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
);

void main() {
  late FakeSoundService engine;

  setUpAll(loadAppFonts);
  tearDown(() => engine.dispose());

  Widget app({
    Brightness brightness = Brightness.light,
    double textScale = 1,
    List<SoundOutput>? outputs,
    bool showLevelling = false,
    bool disableAnimations = true,
    bool isPushed = false,
  }) {
    engine = FakeSoundService(outputs: outputs);
    return ProviderScope(
      overrides: [
        soundServiceProvider.overrideWithValue(engine),
        tuningProvider.overrideWithValue(_tuning),
        autoEqBundleProvider.overrideWithValue(
          FixtureBundle({AutoEqIndex.assetPath: autoEqFixture}),
        ),
      ],
      child: themedApp(
        isPushed
            ? Builder(
                builder: (context) => TextButton(
                  onPressed: () => Navigator.of(context).push(SoundPage.route()),
                  child: const Text('open'),
                ),
              )
            : SoundPage(showLevelling: showLevelling),
        brightness: brightness,
        textScale: textScale,
        disableAnimations: disableAnimations,
      ),
    );
  }

  /// Lets the engine stream, the AutoEq isolate and the frames finish.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5)); // Lets snackbar timers end.
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(find.text(text), 300, scrollable: _page.first);
    // To the middle: at the edges the page's bars lie over it.
    await Scrollable.ensureVisible(tester.element(find.text(text).first), alignment: 0.5);
    await tester.pump();
    await tester.tap(find.text(text).first);
    await settle(tester);
  }

  for (final variant in themeVariants) {
    testWidgets('Sound page lays out in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(app(brightness: variant.brightness, textScale: variant.textScale));
      await settle(tester);

      expect(find.text('Equalizer'), findsWidgets);
      expect(find.text('Playing on: Phone speaker'), findsOneWidget);
      expect(find.text('On · Vocal'), findsOneWidget);
      expect(find.text('Vocal'), findsWidgets);

      // Scrolls through every section so each one is built and laid out.
      await tester.scrollUntilVisible(
        find.text('Loudness levelling'),
        300,
        scrollable: _page.first,
      );
      await tester.pump();
      expect(find.textContaining('Quiet'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Changes are kept separately for each output.'),
        300,
        scrollable: _page.first,
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      await finish(tester);
    });
  }

  for (final gap in const [16, 120]) {
    testWidgets(
      'quick taps on Advanced and Simple ($gap ms apart), then Back',
      (tester) async {
        usePhoneWindow(tester);
        await tester.pumpWidget(app(disableAnimations: false, isPushed: true));
        await tester.tap(find.text('open'));
        await settle(tester);
        for (final view in ['Advanced', 'Simple', 'Advanced', 'Simple']) {
          await tester.tap(find.text(view));
          for (var ms = 0; ms < gap; ms += 16) {
            await tester.pump(const Duration(milliseconds: 16));
          }
        }
        await tester.pageBack();
        for (var i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(tester.takeException(), isNull, reason: 'frame $i');
        }
        expect(find.text('open'), findsOneWidget);
        await finish(tester);
      },
      variant: TargetPlatformVariant.mobile(),
    );
  }

  testWidgets('design sizes: 90 dp sliders, 36 dp presets, Simple/Advanced 48 to touch', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app());
    await settle(tester);

    // S.css `.snd-sl`: 8 + 20 + 48 − 4 + 16 + 2.
    final bass = find.widgetWithText(SoundSlider, 'Bass');
    await tester.scrollUntilVisible(bass, 200, scrollable: _page.first);
    expect(tester.getSize(bass).height, 90);
    expect(tester.getSize(find.byType(SoundPresetChip).first).height, 36);
    expect(tester.getSize(find.byType(SoundViewSwitch)).height, 48);
    // The design's own pills, not Material's segmented buttons or chips.
    expect(find.byType(SegmentedButton<Object>), findsNothing);
    expect(find.byType(FilterChip), findsNothing);

    await tapText(tester, 'Advanced');
    final preamp = find.widgetWithText(SoundSlider, 'Preamp');
    expect(tester.getSize(find.byType(SoundAutoToggle)).height, 32);
    // The Auto toggle (32) makes the name line 32 high instead of 20.
    expect(tester.getSize(preamp).height, 90 + 12);
    // Preamp goes from −15 to +6, so its 0 is not in the middle.
    final zero = find.descendant(of: preamp, matching: find.text('0'));
    final line = tester.getRect(find.descendant(of: preamp, matching: find.byType(GlassSlider)));
    expect(
      tester.getCenter(zero).dx,
      moreOrLessEquals(line.left + 14 + (line.width - 28) * 15 / 21, epsilon: 0.5),
    );
    expect(tester.getRect(zero).top, line.bottom - 4);
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets('the screen reader hears a slider\'s name once, with its value, and Preamp\'s Auto', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    usePhoneWindow(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.scrollUntilVisible(
      find.widgetWithText(SoundSlider, 'Bass'),
      200,
      scrollable: _page.first,
    );
    await tapText(tester, 'Advanced');
    final preamp = find.semantics.byLabel('Preamp').evaluate().single;
    expect(preamp, isSemantics(label: 'Preamp', isSlider: true, hasIncreaseAction: true));
    expect(preamp.value, endsWith('dB'));
    expect(
      find.semantics.byLabel('Auto').evaluate().single,
      isSemantics(isButton: true, hasTapAction: true),
    );
    semantics.dispose();
    await finish(tester);
  });

  testWidgets('a drag to Custom moves nothing, and a picked preset has no tick', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    final bass = find.widgetWithText(SoundSlider, 'Bass');
    await tester.scrollUntilVisible(bass, 200, scrollable: _page.first);
    final before = tester.getRect(bass);
    final preset = find.byType(SoundPresetChip);
    expect(find.descendant(of: preset, matching: find.byType(Icon)), findsNothing);

    await tester.drag(
      find.descendant(of: bass, matching: find.byType(GlassSlider)),
      const Offset(60, 0),
    );
    await settle(tester);
    expect(find.widgetWithText(SoundPresetChip, 'Custom').hitTestable(), findsOneWidget);
    expect(tester.getRect(bass), before);
    await finish(tester);
  });

  for (final isReduced in [false, true]) {
    testWidgets('"Custom" ${isReduced ? 'shows at once without animations' : 'pops in'}', (
      tester,
    ) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(app(disableAnimations: isReduced));
      await settle(tester);
      final bass = find.widgetWithText(SoundSlider, 'Bass');
      await tester.scrollUntilVisible(bass, 200, scrollable: _page.first);
      await tester.drag(
        find.descendant(of: bass, matching: find.byType(GlassSlider)),
        const Offset(60, 0),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final custom = find.widgetWithText(SoundPresetChip, 'Custom');
      double opacity() => tester
          .widget<FadeTransition>(
            find.ancestor(of: custom, matching: find.byType(FadeTransition)).first,
          )
          .opacity
          .value;
      expect(opacity(), isReduced ? 1 : inExclusiveRange(0, 1));
      await tester.pump(const Duration(milliseconds: 420));
      expect(opacity(), closeTo(1, 0.01));
      await finish(tester);
    });
  }

  group('a ready-made preset in place of Custom', () {
    const message = 'Bass boost replaced your Custom points.';
    Finder chip(String name) => find.widgetWithText(SoundPresetChip, name);
    OutputSound soundOf(String outputId) => engine.state.outputById(outputId)!.sound;
    String activeId() => engine.activeOutputId;

    Future<void> tapChip(WidgetTester tester, String name) async {
      await Scrollable.ensureVisible(tester.element(chip(name)), alignment: 0.5);
      await tester.pump();
      await tester.tap(chip(name));
      await settle(tester);
    }

    Future<void> dragBass(WidgetTester tester) async {
      final bass = find.widgetWithText(SoundSlider, 'Bass');
      await Scrollable.ensureVisible(tester.element(bass), alignment: 0.5);
      await tester.pump();
      await tester.drag(
        find.descendant(of: bass, matching: find.byType(GlassSlider)),
        const Offset(60, 0),
      );
      await settle(tester);
    }

    testWidgets('from the sliders: the message, and Undo brings back the levels, the points and '
        'the chip', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(app());
      await settle(tester);
      await dragBass(tester);
      final own = soundOf(activeId());
      expect(own.preset, OutputSound.customPreset);
      expect(own.bassDb, isNot(0));

      await tapChip(tester, 'Bass boost');
      expect(soundOf(activeId()).preset, 'bass');
      expect(find.text(message), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await settle(tester);
      expect(soundOf(activeId()), own);
      expect(chip('Custom').hitTestable(), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400)); // It leaves.
      expect(find.text(message), findsNothing);
      await finish(tester);
    });

    testWidgets('from Advanced points, with another output left alone', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(app());
      await settle(tester);
      final container = ProviderScope.containerOf(tester.element(find.byType(SoundPage)));
      container.read(soundViewModelProvider.notifier).addPoint(1000, 4);
      await settle(tester);
      final own = soundOf(activeId());
      final others = [...engine.state.outputs.where((output) => output.id != activeId())];
      expect(own.preset, OutputSound.customPreset);

      await tapChip(tester, 'Bass boost');
      expect(soundOf(activeId()).points, isNot(own.points));
      // A second preset loses nothing of the user's: no new message, and Undo still goes back.
      await tapChip(tester, 'Vocal');
      expect(find.text('Vocal replaced your Custom points.'), findsNothing);
      await tester.tap(find.text('Undo'));
      await settle(tester);
      expect(soundOf(activeId()), own);
      expect([...engine.state.outputs.where((output) => output.id != activeId())], others);
      await finish(tester);
    });

    testWidgets('from one ready-made preset to another: no message', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(app());
      await settle(tester);
      await tapChip(tester, 'Bass boost');
      await tapChip(tester, 'Classical');
      expect(find.textContaining('replaced your Custom'), findsNothing);
      expect(find.text('Undo'), findsNothing);
      await finish(tester);
    });

    testWidgets('it stays 5 s and waits while touched', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(app());
      await settle(tester);
      await dragBass(tester);
      await tapChip(tester, 'Bass boost'); // Settling took 0.4 s.
      await tester.pump(const Duration(milliseconds: 4200));
      expect(find.text(message), findsOneWidget);
      final finger = await tester.startGesture(tester.getCenter(find.text(message)));
      await tester.pump(const Duration(seconds: 8));
      expect(find.text(message), findsOneWidget, reason: 'held');
      await finger.up();
      await tester.pump(); // The time goes on from here.
      await tester.pump(const Duration(milliseconds: 1000));
      expect(find.text(message), findsOneWidget, reason: 'a moment is left after a touch');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(); // It starts to leave.
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
      expect(find.text(message), findsNothing);
      await finish(tester);
    });

    testWidgets('Undo still works after the page has closed', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(app(isPushed: true));
      await tester.tap(find.text('open'));
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
      await dragBass(tester);
      final own = soundOf(activeId());
      await tapChip(tester, 'Bass boost');
      Navigator.of(tester.element(find.byType(SoundPage))).pop();
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(SoundPage), findsNothing);
      await tester.tap(find.text('Undo'));
      await settle(tester);
      expect(soundOf(activeId()), own);
      await finish(tester);
    });

    testWidgets('Undo after the page was opened again: the page shows the restored levels, and the '
        'next change keeps them', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(app(isPushed: true));
      await tester.tap(find.text('open'));
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
      await dragBass(tester);
      final own = soundOf(activeId());
      await tapChip(tester, 'Bass boost');
      Navigator.of(tester.element(find.byType(SoundPage))).pop();
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('open'));
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Undo'));
      await settle(tester);
      expect(soundOf(activeId()), own);
      final container = ProviderScope.containerOf(tester.element(find.byType(SoundPage)));
      expect(container.read(soundViewModelProvider).selectedOutput!.sound, own);
      container.read(soundViewModelProvider.notifier).setTreble(1);
      await settle(tester);
      expect(soundOf(activeId()), own.copyWith(trebleDb: 1));
      await finish(tester);
    });

    for (final (size, textScale) in const [
      (Size(360, 640), largeTextScale),
      (Size(800, 360), 1.0),
      (Size(800, 360), largeTextScale),
    ]) {
      testWidgets('the message is whole on ${size.width.round()} × ${size.height.round()} at '
          '${(textScale * 100).round()}% text', (tester) async {
        usePhoneWindow(tester, size: size);
        await tester.pumpWidget(app(textScale: textScale));
        await settle(tester);
        ProviderScope.containerOf(
          tester.element(find.byType(SoundPage)),
        ).read(soundViewModelProvider.notifier).setBass(6);
        await settle(tester);
        await tapChip(tester, 'Bass boost');
        final screen = Offset.zero & size;
        for (final text in [message, 'Undo']) {
          final rect = tester.getRect(find.text(text));
          expect(screen.contains(rect.topLeft) && screen.contains(rect.bottomRight), isTrue);
        }
        expect(tester.takeException(), isNull);
        await finish(tester);
      });
    }
  });

  testWidgets('the hint about forgetting shows only with a Bluetooth device', (tester) async {
    const hint = 'Press and hold a Bluetooth device to forget it.';
    usePhoneWindow(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    expect(find.text(hint), findsNothing);
    await finish(tester);
    engine.dispose();

    await tester.pumpWidget(
      app(
        outputs: [
          ...FakeSoundService.fixedOutputs(),
          const SoundOutput(
            id: 'bt-1',
            name: 'Test buds',
            kind: SoundOutputKind.bluetooth,
            isNew: false,
            sound: FakeSoundService.flat,
          ),
        ],
      ),
    );
    await settle(tester);
    expect(find.text(hint), findsOneWidget);
    await finish(tester);
  });

  testWidgets('the selection pill and the curve colour follow the chosen output', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app());
    await settle(tester);

    Color accent() => tester.widget<SoundAccentScope>(find.byType(SoundAccentScope)).color;
    Rect pill() =>
        tester.getRect(find.byWidgetPredicate((w) => w is GlassDropTarget && w.isPicked).first);
    Rect chip(String name) =>
        tester.getRect(find.ancestor(of: find.text(name), matching: find.byType(InkWell)).first);

    final phoneColour = accent();
    expect(pill(), chip('Phone speaker'));

    await tester.tap(find.text('Wired').first);
    await settle(tester);
    expect(pill(), chip('Wired'));
    expect(accent(), isNot(phoneColour));
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets('Advanced view shows the clip warning, and Lower preamp fixes it', (tester) async {
    usePhoneWindow(tester);
    final loud = FakeSoundService.flat.copyWith(
      preset: 'custom',
      bassDb: 6,
      isPreampAuto: false,
      preampDb: 0,
    );
    final outputs = [
      for (final output in FakeSoundService.fixedOutputs())
        output.id == SoundOutput.phoneId ? output.copyWith(sound: loud) : output,
    ];
    await tester.pumpWidget(app(outputs: outputs));
    await settle(tester);

    await tapText(tester, 'Advanced');
    expect(find.textContaining('Tap the graph to add a point'), findsOneWidget);
    expect(find.text('Some songs may distort.'), findsOneWidget);

    await tapText(tester, 'Lower preamp');
    expect(find.textContaining('Preamp lowered to'), findsOneWidget);
    expect(find.text('Some songs may distort.'), findsNothing);
    final saved = engine.saved.last.sound;
    expect(saved.preampDb, lessThan(0));
    expect(saved.isPreampAuto, isFalse);
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets('a double tap on Remove of the headphone correction adds no point', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.text('Wired').first);
    await settle(tester);
    await tapText(tester, 'Find your headphones');
    await tester.tap(find.text('Sennheiser HD 600').last);
    await settle(tester);
    await tapText(tester, 'Advanced');
    final points = engine.saved.last.sound.points.length;
    final remove = find.text('Remove');
    await Scrollable.ensureVisible(tester.element(remove), alignment: 0.5);
    await tester.pump();
    await doubleTap(tester, remove);
    await settle(tester);
    expect(engine.saved.last.sound.autoEqId, isNull);
    expect(engine.saved.last.sound.points, hasLength(points));
    await finish(tester);
  });

  testWidgets('a double tap on Lower preamp switches nothing below', (tester) async {
    usePhoneWindow(tester);
    final loud = FakeSoundService.flat.copyWith(
      preset: 'custom',
      bassDb: 6,
      isPreampAuto: false,
      preampDb: 0,
    );
    await tester.pumpWidget(
      app(
        outputs: [
          for (final output in FakeSoundService.fixedOutputs())
            output.id == SoundOutput.phoneId ? output.copyWith(sound: loud) : output,
        ],
      ),
    );
    await settle(tester);
    final lower = find.text('Lower preamp');
    await tester.scrollUntilVisible(lower, 300, scrollable: _page.first);
    await Scrollable.ensureVisible(tester.element(lower), alignment: 0.5);
    await tester.pump();
    await doubleTap(tester, lower);
    await settle(tester);
    expect(find.text('Some songs may distort.'), findsNothing);
    expect(engine.saved, hasLength(1));
    expect(find.byType(BottomSheet), findsNothing);
    await finish(tester);
  });

  // Review R2-E01: a slow drag up on a point scrolled the page and left the point where it was.
  testWidgets('a slow vertical drag on a point moves the point, not the page', (tester) async {
    useS23Window(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await tapText(tester, 'Advanced');
    final scroll = tester.state<ScrollableState>(_page.first).position;
    final pointTwo = find.bySemanticsLabel(RegExp('^Point 2'));
    // To the middle: at the edges the page's bars lie over it.
    await Scrollable.ensureVisible(tester.element(pointTwo), alignment: 0.5);
    await tester.pump();
    final offsetBefore = scroll.pixels;
    final savesBefore = engine.saved.length;

    // 60 dp up over 1.2 s in small steps, like a finger.
    final gesture = await tester.startGesture(tester.getCenter(pointTwo));
    for (var i = 0; i < 30; i++) {
      await gesture.moveBy(const Offset(0, -2));
      await tester.pump(const Duration(milliseconds: 40));
    }
    // The bubble and the card below name the same level (the bubble was one step behind).
    final card = tester.widgetList<Text>(find.textContaining(' · Q ')).first.data!;
    expect(find.text(card.substring(0, card.indexOf(' · Q '))), findsOneWidget);
    await gesture.up();
    await settle(tester);

    expect(scroll.pixels, offsetBefore, reason: 'the page scrolled');
    expect(engine.saved.length, greaterThan(savesBefore));
    expect(engine.saved.last.sound.points[1].gainDb, greaterThan(2.5));

    // A drag outside the graph (below it) still scrolls the page.
    final graph = tester.getRect(find.byType(EqCurveView));
    await tester.dragFrom(Offset(graph.center.dx, graph.bottom + 120), const Offset(0, 200));
    await settle(tester);
    expect(scroll.pixels, lessThan(offsetBefore));
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets('a new device that connects while the page is open is announced', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app());
    await settle(tester);

    engine.connect('Buds');
    await settle(tester);

    expect(find.text('Buds connected. It starts flat, with its own settings.'), findsOneWidget);
    expect(find.text('Playing on: Buds'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('Copy settings of a new device works after the page has closed', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    engine.connect('Buds');
    await settle(tester);
    final phone = (await engine.read()).outputById(SoundOutput.phoneId)!;
    expect((await engine.read()).activeOutput!.sound, isNot(phone.sound));

    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .pushReplacement(MaterialPageRoute<void>(builder: (_) => const Scaffold())),
    );
    await settle(tester);
    await settle(tester);
    expect(find.byType(SoundPage), findsNothing);
    await tester.tap(find.text('Copy settings'));
    await settle(tester);
    await tester.tap(find.text('Phone speaker'));
    await settle(tester);
    expect((await engine.read()).activeOutput!.sound, phone.sound);

    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect((await engine.read()).activeOutput!.sound, isNot(phone.sound));
    await finish(tester);
  });

  testWidgets('AutoEq sheet lists popular models and applies one', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app());
    await settle(tester);

    await tester.tap(find.text('Wired').first);
    await settle(tester);
    await tapText(tester, 'Find your headphones');
    expect(find.text('Café Buds'), findsOneWidget);
    expect(find.textContaining('Jaakko Pasanen'), findsOneWidget);

    await tester.tap(find.text('Sennheiser HD 600').last);
    await settle(tester);

    expect(find.text('AutoEq on for Wired: Sennheiser HD 600'), findsOneWidget);
    expect(engine.saved.last.sound.autoEqId, 'o-hd-600');
    expect(engine.saved.last.sound.autoEqFilters, hasLength(3));
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets('the correction goes to the device it was picked for, also when that one goes away', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app());
    engine.connect('Buds');
    await settle(tester);
    await tapText(tester, 'Find your headphones');
    expect(find.textContaining('sound for Buds'), findsOneWidget);
    engine.playOn(SoundOutput.phoneId);
    await settle(tester);
    await tester.tap(find.text('Sennheiser HD 600').last);
    await settle(tester);
    expect(find.text('AutoEq on for Buds: Sennheiser HD 600'), findsOneWidget);
    final sound = await engine.read();
    expect(sound.outputById('bt:Buds')!.sound.autoEqId, 'o-hd-600');
    expect(sound.outputById(SoundOutput.phoneId)!.sound.autoEqId, isNull);
    await finish(tester);
  });

  for (final (edge, step) in [('top', -20.0), ('bottom', 20.0)]) {
    testWidgets('Undo puts a point dragged off the $edge back where it was', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(app());
      await settle(tester);
      await tapText(tester, 'Advanced');
      const index = 2;
      await Scrollable.ensureVisible(
        tester.element(find.bySemanticsLabel(RegExp('^Point ${index + 1}'))),
        alignment: 0.5,
      );
      await tester.pump();
      final before = (await engine.read()).activeOutput!.sound.points;
      final graph = tester.getRect(find.byType(EqCurveView));
      final finger = await tester.startGesture(
        graph.topLeft +
            EqCurveGeometry(graph.size).pointAt(before[index].frequencyHz, before[index].gainDb),
      );
      for (var i = 0; i < 16; i++) {
        await finger.moveBy(Offset(0, step));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(find.text('Release to remove'), findsWidgets);
      await finger.up();
      await settle(tester);
      expect((await engine.read()).activeOutput!.sound.points, hasLength(before.length - 1));
      await tester.tap(find.text('Undo'));
      await settle(tester);
      expect((await engine.read()).activeOutput!.sound.points, before);
      await finish(tester);
    });
  }

  testWidgets('turning levelling off from the shortcut keeps the page where it is', (tester) async {
    // The S23 screen (1080 x 2340 px at 2.625), where the review saw the jump to the top.
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(showLevelling: true));
    await settle(tester);
    await tester.pump(const Duration(seconds: 2)); // The scroll to levelling and its outline.
    await settle(tester);
    final position = tester.state<ScrollableState>(_page.first).position;
    expect(position.pixels, greaterThan(0));

    await tester.tap(find.text('Loudness levelling'));
    await settle(tester);

    expect(engine.saved.last.sound.isLevellingOn, isFalse);
    // The page only gives back the space the target choice took; it never jumps to the top.
    expect(position.pixels, greaterThan(0));
    expect(position.pixels, moreOrLessEquals(position.maxScrollExtent));
    expect(tester.getRect(find.byType(GlassSwitch).last).bottom, lessThan(2340 / 2.625));
    await finish(tester);
  });

  testWidgets('Soften loud parts shows only with levelling on, and is saved for the output', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app(showLevelling: true));
    await settle(tester);
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    expect(find.text('Also evens out loud parts within a song'), findsOneWidget);

    await tapText(tester, 'Soften loud parts');
    expect(engine.saved.last.sound, FakeSoundService.phoneDefault.copyWith(isSofteningOn: true));
    expect(tester.widget<GlassSwitch>(find.byType(GlassSwitch).last).value, isTrue);

    await tapText(tester, 'Loudness levelling');
    expect(find.text('Soften loud parts'), findsNothing);
    expect(engine.saved.last.sound.isSofteningOn, isTrue); // Kept for when levelling is on again.
    await finish(tester);
  });

  testWidgets('headphone correction is greyed out on the phone speaker, with the reason', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app());
    await settle(tester);

    await tester.scrollUntilVisible(
      find.text('Only for headphones, not the phone speaker.'),
      300,
      scrollable: _page.first,
    );
    await tester.tap(find.text('Find your headphones'));
    await settle(tester);

    expect(find.text('Café Buds'), findsNothing); // The sheet did not open.
    await finish(tester);
  });

  testWidgets('the headphone search stays above the keyboard when nothing matches', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.text('Wired').first);
    await settle(tester);
    await tapText(tester, 'Find your headphones');

    // A keyboard 300 dp tall, as on the S23.
    const keyboardHeight = 300.0;
    tester.view.viewInsets = const FakeViewPadding(bottom: keyboardHeight * 2);
    await tester.enterText(find.byType(TextField), 'qqqx');
    await settle(tester);

    final keyboardTop = phoneSize.height - keyboardHeight;
    expect(find.text('No headphones match “qqqx”'), findsOneWidget);
    expect(tester.getRect(find.byType(TextField)).bottom, lessThan(keyboardTop));
    expect(tester.getRect(find.text('No headphones match “qqqx”')).bottom, lessThan(keyboardTop));
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  for (final scale in [1.0, 1.3, largeTextScale]) {
    testWidgets('loudness targets show name and number whole at text x$scale', (tester) async {
      useS23Window(tester);
      await tester.pumpWidget(app(textScale: scale));
      await settle(tester); // Levelling is on, so the targets show.
      for (final target in ['Quiet −18', 'Normal −14', 'Loud −11']) {
        // At large text the number goes under the word.
        final label = find.text(scale > 1 ? target.replaceFirst(' ', '\n') : target);
        await tester.scrollUntilVisible(label, 200, scrollable: _page.first);
        expectTextWhole(
          tester,
          label,
          within: find.ancestor(of: label, matching: find.byType(InkWell)).first,
        );
      }
      expect(tester.takeException(), isNull);
      await finish(tester);
    });
  }
}
