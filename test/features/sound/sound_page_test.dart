import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/sound/autoeq_index.dart';
import 'package:music_player/data/sound/autoeq_loader.dart';
import 'package:music_player/features/sound/sound_page.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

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
        const SoundPage(),
        brightness: brightness,
        textScale: textScale,
        disableAnimations: true,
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
    await tester.pump();
    await tester.tap(find.text(text).first);
    await settle(tester);
  }

  for (final variant in themeVariants) {
    testWidgets('Sound page lays out in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(app(brightness: variant.brightness, textScale: variant.textScale));
      await settle(tester);

      expect(find.text('Sound'), findsWidgets);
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

  testWidgets('AutoEq sheet lists popular models and applies one', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app());
    await settle(tester);

    await tapText(tester, 'Find your headphones');
    expect(find.text('Café Buds'), findsOneWidget);
    expect(find.textContaining('Jaakko Pasanen'), findsOneWidget);

    await tester.tap(find.text('Sennheiser HD 600').last);
    await settle(tester);

    expect(find.text('AutoEq on for Phone speaker: Sennheiser HD 600'), findsOneWidget);
    expect(engine.saved.last.sound.autoEqId, 'o-hd-600');
    expect(engine.saved.last.sound.autoEqFilters, hasLength(3));
    expect(tester.takeException(), isNull);
    await finish(tester);
  });
}
