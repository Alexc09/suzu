import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/song_file_job_wiring.dart';
import 'package:music_player/app/wiring/song_file_wiring.dart';
import 'package:music_player/core/song_file/song_file_seam.dart';
import 'package:music_player/core/widgets/action_rows.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/features/sound/effects/effects_bar.dart';
import 'package:music_player/features/sound/effects/effects_sheet.dart';
import 'package:music_player/features/sound/effects/song_file_job_line.dart';
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/fake_song_file_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/song_file_service.dart';

import '../../core/ui_test_kit.dart';

/// "Save as a song file" in EQ & FX: the dashed row under the bar, and the line in place of it while
/// a song file is made.
void main() {
  late FakeEffectsService effects;
  late FakeSoundService sound;
  late FakeSongFileService files;
  late List<int> opened;
  final shot = GlobalKey();

  setUpAll(loadAppFonts);
  setUp(() {
    effects = FakeEffectsService();
    sound = FakeSoundService();
    files = FakeSongFileService();
    opened = [];
  });
  tearDown(() {
    effects.dispose();
    sound.dispose();
    unawaited(files.dispose());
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
    bool isServiceReady = true,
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
            songFileServiceProvider.overrideWithValue(files),
            isSongFileServiceReadyProvider.overrideWithValue(isServiceReady),
            ...songFileJobOverrides(),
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

  test('the way in is there, but not where the service is missing', () {
    final now = ProviderContainer(overrides: songFileOverrides());
    addTearDown(now.dispose);
    expect(now.read(openSongFileProvider), isNotNull);
    final without = ProviderContainer(
      overrides: [...songFileOverrides(), isSongFileServiceReadyProvider.overrideWithValue(false)],
    );
    addTearDown(without.dispose);
    expect(without.read(openSongFileProvider), isNull);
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

  group('while a song file is made:', () {
    const file = 'Paper Lanterns (Edited).mp3';
    const title = 'Saving “$file”';
    const goesOn = 'Goes on when you close this';
    final line = find.byType(SongFileJobLine);

    SongFileStatus save({int? percent = 37, int songId = 7}) =>
        SongFileStatus(songId: songId, fileName: file, percent: percent, isRunning: true);

    double? barValue(WidgetTester tester) => tester
        .widget<LinearProgressIndicator>(
          find.descendant(of: line, matching: find.byType(LinearProgressIndicator)),
        )
        .value;

    void expectLine() {
      expect(find.descendant(of: line, matching: find.text(title)), findsOneWidget);
      expect(row, findsNothing);
    }

    void expectRow() {
      expect(line, findsNothing);
      expect(row, findsOneWidget);
    }

    for (final (whose, playing) in [('of this song', 7), ('of another song', 8), ('alone', null)]) {
      testWidgets('the line is there in place of the row, for a save $whose', (tester) async {
        await open(tester, songId: playing);
        expect(line, findsNothing);
        files
          ..running = save()
          ..progress(0);
        await settle(tester);
        expectLine();
      });
    }

    testWidgets('it says how far the save is, and goes at the end', (tester) async {
      files.running = save();
      await open(tester);
      expect(find.text('37% · goes on when you close this'), findsOneWidget);
      expect(barValue(tester), 0.37);
      files.progress(82);
      await settle(tester);
      expect(find.text('82% · goes on when you close this'), findsOneWidget);
      expect(barValue(tester), 0.82);
      files.finish();
      await settle(tester);
      expectRow();
    });

    testWidgets('it goes when the save fails', (tester) async {
      files.running = save();
      await open(tester);
      expectLine();
      files.fail(SongFileProblem.noSpace);
      await settle(tester);
      expectRow();
    });

    testWidgets('a moving bar while the length is not known', (tester) async {
      files.running = save(percent: null);
      await open(tester);
      expectLine();
      expect(find.text(goesOn), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);
      expect(barValue(tester), isNull);
    });

    testWidgets('Cancel stops the save', (tester) async {
      files.running = save();
      await open(tester);
      await tester.tap(find.descendant(of: line, matching: find.text('Cancel')));
      await settle(tester);
      expect(files.cancelCount, 1);
      expectRow();
    });

    testWidgets('a late answer does not bring back a save that ended', (tester) async {
      files
        ..running = save()
        ..holdStatus = Completer();
      await open(tester);
      expectRow();
      files.finish();
      files.holdStatus!.complete();
      await settle(tester);
      expectRow();
    });

    testWidgets('no line while the phone’s side is not there', (tester) async {
      files.running = save();
      await open(tester, isServiceReady: false);
      expectRow();
    });

    testWidgets('the screen reader hears the percent in steps of 25', (tester) async {
      final semantics = tester.ensureSemantics();
      files.running = save(percent: 82);
      await open(tester);
      expect(
        tester.getSemantics(find.bySemanticsLabel(title)),
        isSemantics(label: title, value: '75%', isLiveRegion: true),
      );
      semantics.dispose();
    });

    for (final (name, size, brightness, scale) in [
      ('line-light', phoneSize, Brightness.light, 1.0),
      ('line-dark', phoneSize, Brightness.dark, 1.0),
      ('line-320-200-text-light', const Size(320, 700), Brightness.light, 2.0),
      ('line-320-200-text-dark', const Size(320, 700), Brightness.dark, 2.0),
    ]) {
      for (final percent in [37, null]) {
        final picked = percent == null ? '$name-moving' : name;
        testWidgets('fits: $picked', (tester) async {
          files.running = save(percent: percent);
          await open(tester, size: size, brightness: brightness, textScale: scale);
          await tester.ensureVisible(line);
          await tester.pump(const Duration(milliseconds: 300));
          final box = tester.getRect(
            find.descendant(of: line, matching: find.byType(DecoratedBox)).first,
          );
          final sheet = tester.getRect(find.byType(EffectsSheet));
          expect((box.left - sheet.left, sheet.right - box.right), (16, 16));
          for (final text in tester.renderObjectList<RenderParagraph>(
            find.descendant(of: line, matching: find.byType(RichText)),
          )) {
            final drawn = text.localToGlobal(Offset.zero) & text.size;
            expect(box.contains(drawn.topLeft) && box.contains(drawn.bottomRight), isTrue);
            expect(text.didExceedMaxLines, isFalse);
            // Not one word that is broken in two, but for the file name's own.
            expect(text.size.width, greaterThanOrEqualTo(text.getMinIntrinsicWidth(0) - 0.5));
          }
          expect(tester.takeException(), isNull);
          await picture(tester, picked);
        });
      }
    }
  });
}
