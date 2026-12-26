import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/song_file_menu_wiring.dart';
import 'package:music_player/core/song_file/song_file_menu.dart';
import 'package:music_player/core/song_file/song_file_seam.dart';
import 'package:music_player/data/settings/speed_pitch_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/features/sound/effects/effects_sheet.dart';
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/fake_song_file_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/song_file_service.dart';

import '../core/ui_test_kit.dart';
import '../data/settings/full_settings_store.dart';

/// A tap on "Save as a song file…" in a song's ⋮: the sheet, or EQ & FX while nothing is set.
void main() {
  const songId = 7;
  late _HeldEffectsService effects;
  late FakeSoundService sound;
  late FakeSongFileService songFiles;
  late List<int> opened;
  int? playing;

  setUpAll(loadAppFonts);
  setUp(() {
    effects = _HeldEffectsService();
    sound = FakeSoundService();
    songFiles = FakeSongFileService();
    opened = [];
    playing = null;
  });
  tearDown(() async {
    effects.dispose();
    sound.dispose();
    await songFiles.dispose();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  /// Taps the item on a page that has not read the effects before.
  Future<void> tapItem(
    WidgetTester tester, {
    Map<String, Object?> saved = const {},
    SettingsStore? store,
  }) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedSettingsStoreProvider.overrideWithValue(store ?? InMemorySettingsStore(saved)),
          effectsServiceProvider.overrideWithValue(effects),
          soundServiceProvider.overrideWithValue(sound),
          songFileServiceProvider.overrideWithValue(songFiles),
          openSongFileProvider.overrideWithValue((_, id) => opened.add(id)),
          songFileMenuOverride(),
          songFileRowSongProvider.overrideWith((ref) => playing),
        ],
        child: themedApp(
          Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () =>
                  songFileMenuItem(context, ref.read(songFileMenuProvider), songId)!.onSelected(),
              child: const Text('item'),
            ),
          ),
          disableAnimations: true,
        ),
      ),
    );
    await tester.tap(find.text('item'));
    await settle(tester);
  }

  void expectSheet() {
    expect(opened, [songId]);
    expect(find.byType(EffectsSheet), findsNothing);
  }

  void expectEffects() {
    expect(opened, isEmpty);
    expect(find.byType(EffectsSheet), findsOneWidget);
  }

  void saveRuns({required int songId}) => songFiles.running = SongFileStatus(
    songId: songId,
    fileName: 'Paper Lanterns (Edited).mp3',
    percent: 40,
    isRunning: true,
  );

  testWidgets('an effect is on: the sheet for that song', (tester) async {
    effects.effects = const SoundEffects(isOn: true, reverb: 30);
    await tapItem(tester);
    expectSheet();
  });

  testWidgets('on a full phone, where nothing can be saved, it opens all the same', (tester) async {
    await tapItem(tester, store: FullSettingsStore()..isFull = true);
    expectEffects();
  });

  testWidgets('only the speed is set: the sheet', (tester) async {
    await tapItem(
      tester,
      saved: {SpeedPitchStore.speedKey: 1.25, SpeedPitchStore.pitchSemitonesKey: 0},
    );
    expectSheet();
  });

  testWidgets('nothing is set: EQ & FX', (tester) async {
    await tapItem(tester);
    expectEffects();
  });

  for (final other in [null, songId + 1]) {
    testWidgets('its row in EQ & FX is for the picked song while ${other ?? 'none'} plays', (
      tester,
    ) async {
      playing = other;
      await tapItem(tester);
      expectEffects();
      ProviderScope.containerOf(
        tester.element(find.byType(EffectsSheet)),
      ).read(effectsProvider.notifier).setAmount(SoundEffect.reverb, 30);
      await settle(tester);
      await tester.tap(find.text('Save as a song file'));
      await settle(tester);
      expectSheet();
    });
  }

  testWidgets('the effects are switched off: EQ & FX', (tester) async {
    effects.effects = const SoundEffects(reverb: 30);
    await tapItem(tester);
    expectEffects();
  });

  testWidgets('nothing is set but this song is being saved: the sheet', (tester) async {
    saveRuns(songId: songId);
    await tapItem(tester);
    expectSheet();
  });

  testWidgets('nothing is set and another song is being saved: EQ & FX', (tester) async {
    saveRuns(songId: songId + 1);
    await tapItem(tester);
    expectEffects();
  });

  testWidgets('a tap before the saved effects are read waits for them', (tester) async {
    effects
      ..effects = const SoundEffects(isOn: true, reverb: 30)
      ..hold = Completer();
    await tapItem(tester);
    expect(opened, isEmpty);
    expect(find.byType(EffectsSheet), findsNothing);
    effects.hold!.complete();
    await settle(tester);
    expectSheet();
  });

  test('no item while the app can not open the sheet', () {
    final container = ProviderContainer(overrides: [songFileMenuOverride()]);
    addTearDown(container.dispose);
    expect(container.read(songFileMenuProvider), isNull);
  });
}

/// Reads only after [hold], when there is one.
class _HeldEffectsService extends FakeEffectsService {
  Completer<void>? hold;

  @override
  Future<SoundEffects> read() async {
    await hold?.future;
    return super.read();
  }
}
