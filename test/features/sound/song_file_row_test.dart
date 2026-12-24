import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/song_file_wiring.dart';
import 'package:music_player/core/song_file/song_file_seam.dart';
import 'package:music_player/core/widgets/action_rows.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/features/sound/effects/effects_bar.dart';
import 'package:music_player/features/sound/effects/effects_sheet.dart';
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';

/// "Save as a song file" in EQ & FX: the dashed row under the bar.
void main() {
  late FakeEffectsService effects;
  late FakeSoundService sound;
  late List<int> opened;
  final shot = GlobalKey();

  setUpAll(loadAppFonts);
  setUp(() {
    effects = FakeEffectsService();
    sound = FakeSoundService();
    opened = [];
  });
  tearDown(() {
    effects.dispose();
    sound.dispose();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<ProviderContainer> open(
    WidgetTester tester, {
    int? songId = 7,
    bool isThere = true,
    Size size = phoneSize,
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    usePhoneWindow(tester, size: size);
    await tester.pumpWidget(
      RepaintBoundary(
        key: shot,
        child: ProviderScope(
          overrides: [
            sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
            effectsServiceProvider.overrideWithValue(effects),
            soundServiceProvider.overrideWithValue(sound),
            songFileRowSongProvider.overrideWithValue(songId),
            if (isThere) openSongFileProvider.overrideWithValue((_, id) => opened.add(id)),
          ],
          child: themedApp(
            Builder(
              builder: (context) =>
                  TextButton(onPressed: () => showEffectsSheet(context), child: const Text('open')),
            ),
            brightness: brightness,
            textScale: textScale,
            disableAnimations: true,
          ),
        ),
      ),
    );
    await settle(tester);
    await tester.tap(find.text('open'));
    await settle(tester);
    expect(find.byType(EffectsSheet), findsOneWidget);
    return ProviderScope.containerOf(tester.element(find.byType(EffectsSheet)));
  }

  final row = find.widgetWithText(ActionRowButton, 'Save as a song file');
  const note = 'A new file with this sound. The song stays as it is.';

  /// Only with SONG_FILE_PICTURES set to a folder.
  Future<void> picture(WidgetTester tester, String name) async {
    final folder = Platform.environment['SONG_FILE_PICTURES'];
    if (folder == null) return;
    final boundary = shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$folder/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  testWidgets('a tap closes EQ & FX and opens the sheet for the song that plays', (tester) async {
    final container = await open(tester);
    container.read(effectsProvider.notifier).toggle(SoundEffect.reverb);
    await settle(tester);
    expect(find.descendant(of: row, matching: find.text(note)), findsOneWidget);
    await tester.tap(row);
    await settle(tester);
    expect(opened, [7]);
    expect(find.byType(EffectsSheet), findsNothing);
  });

  testWidgets('faded while nothing is set, and while the effects are off', (tester) async {
    final container = await open(tester);
    final semantics = tester.ensureSemantics();
    Future<void> expectFaded(String reason) async {
      expect(find.descendant(of: row, matching: find.text(reason)), findsOneWidget);
      expect(
        tester.getSemantics(find.text('Save as a song file')),
        isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
      );
      await tester.tap(row, warnIfMissed: false);
      await settle(tester);
      expect(opened, isEmpty);
    }

    await expectFaded('Set an effect, a speed or a pitch first.');
    final controller = container.read(effectsProvider.notifier)..toggle(SoundEffect.reverb);
    controller.setOn(isOn: false);
    await settle(tester);
    await expectFaded('Effects are off. Switch them on first.');
    // The user's own speed is heard, whatever the switch says.
    controller.setOwnSpeed(1.25);
    await settle(tester);
    expect(find.text(note), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('hidden while no song plays; the bar still says Save sound', (tester) async {
    final container = await open(tester, songId: null);
    container.read(effectsProvider.notifier).toggle(SoundEffect.reverb);
    await settle(tester);
    expect(row, findsNothing);
    expect(
      find.descendant(of: find.byType(EffectsBar), matching: find.text('Save sound')),
      findsOneWidget,
    );
  });

  testWidgets('hidden while the app does not open it, and the bar says Save', (tester) async {
    final container = await open(tester, isThere: false);
    container.read(effectsProvider.notifier).toggle(SoundEffect.reverb);
    await settle(tester);
    expect(row, findsNothing);
    expect(
      find.descendant(of: find.byType(EffectsBar), matching: find.text('Save')),
      findsOneWidget,
    );
  });

  test('the app shows no way in until the service is there', () {
    final now = ProviderContainer(overrides: songFileOverrides());
    addTearDown(now.dispose);
    expect(now.read(openSongFileProvider), isNull);
    final later = ProviderContainer(
      overrides: [...songFileOverrides(), isSongFileServiceReadyProvider.overrideWithValue(true)],
    );
    addTearDown(later.dispose);
    expect(later.read(openSongFileProvider), isNotNull);
  });

  for (final (name, size, brightness, scale) in [
    ('row-light', phoneSize, Brightness.light, 1.0),
    ('row-dark', phoneSize, Brightness.dark, 1.0),
    ('row-360', const Size(360, 780), Brightness.light, 1.0),
    ('row-320-200-text', const Size(320, 700), Brightness.light, 2.0),
  ]) {
    testWidgets('fits: $name', (tester) async {
      final container = await open(tester, size: size, brightness: brightness, textScale: scale);
      await picture(tester, '$name-faded');
      container.read(effectsProvider.notifier).toggle(SoundEffect.reverb);
      await settle(tester);
      await tester.ensureVisible(row);
      await tester.pump();
      final box = tester.getRect(row);
      final sheet = tester.getRect(find.byType(EffectsSheet));
      expect((box.left - sheet.left, sheet.right - box.right), (16, 16));
      expect(box.height, greaterThanOrEqualTo(56));
      expectTextWhole(tester, find.text('Save sound'));
      expect(tester.takeException(), isNull);
      await picture(tester, name);
    });
  }
}
