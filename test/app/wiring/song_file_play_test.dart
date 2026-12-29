import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/app.dart';
import 'package:music_player/app/app_overrides.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/app/wiring/song_file_play.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/lyrics/lyrics_providers.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/features/library_scan/music_folder_choices.dart';
import 'package:music_player/features/now_playing/now_playing_page.dart';
import 'package:music_player/features/settings/app_settings.dart';
import 'package:music_player/features/song_file/song_file_state.dart';
import 'package:music_player/features/sound/sound_view_model.dart';
import 'package:music_player/platform/automatic_backup_service.dart';
import 'package:music_player/platform/fake_analysis_job_service.dart';
import 'package:music_player/platform/fake_car_service.dart';
import 'package:music_player/platform/fake_chord_service.dart';
import 'package:music_player/platform/fake_contrast_service.dart';
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/fake_library_chords_service.dart';
import 'package:music_player/platform/fake_playback_settings_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/fake_song_trash_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/fake_system_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/playback_settings_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import '../../features/library_scan/scan_test_kit.dart';
import '../../features/search/search_test_kit.dart';
import '../../platform/platform_test_kit.dart' show ManualTimers;

/// Play on "Saved", in the whole app: the new file without what is in it already, and Undo.

const int _newFile = 900;
const String _effectsOff = 'Effects off, so you hear the file as it was saved';
const String _allOff = 'Effects and equalizer off, so you hear the file as it was saved';
const String _equalizerOff = 'Equalizer off, so you hear the file as it was saved';
const String _speedNormal = 'Normal speed and pitch, so you hear the file as it was saved';
const String _speedNormalEqualizerOff =
    'Equalizer off, normal speed and pitch, so you hear the file as it was saved';

const SpeedPitch _ownPitch = SpeedPitch(speed: 1, pitchSemitones: -3.86);
const SpeedPitch _ownBoth = SpeedPitch(speed: 1.25, pitchSemitones: -3.86);

/// Slower than all that Play does after it, so that not waiting for it shows.
class _SlowEffects extends FakeEffectsService {
  @override
  Future<void> save(SoundEffects effects) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await super.save(effects);
  }
}

class _SlowSound extends FakeSoundService {
  _SlowSound({super.activeOutputId, super.outputs});

  @override
  Future<void> save(SoundOutput output) async {
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await super.save(output);
  }
}

class _Player extends FakePlayerService {
  _Player(this._onQueue) : super(periodicTimer: ManualTimers().create);

  final VoidCallback _onQueue;

  @override
  Future<void> setSpeedAndPitch(double speed, double pitchSemitones) async {
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await super.setSpeedAndPitch(speed, pitchSemitones);
  }

  @override
  Future<void> setQueue(
    List<QueueItem> items, {
    int startIndex = 0,
    int startPositionMs = 0,
    bool playWhenReady = true,
    int? openedFileId,
  }) {
    _onQueue();
    return super.setQueue(
      items,
      startIndex: startIndex,
      startPositionMs: startPositionMs,
      playWhenReady: playWhenReady,
      openedFileId: openedFileId,
    );
  }
}

const SoundOutput _car = SoundOutput(
  id: 'bt:Car',
  name: 'Car',
  kind: SoundOutputKind.bluetooth,
  isNew: false,
  sound: FakeSoundService.flat,
);

class _App {
  _App(this.tester, {List<SoundOutput>? outputs, String activeOutputId = SoundOutput.phoneId})
    : sound = _SlowSound(outputs: outputs, activeOutputId: activeOutputId);

  final WidgetTester tester;
  final _SlowSound sound;
  final effects = _SlowEffects();
  final library = ChangingLibraryService(songs: [songRecord(1)], covers: {});
  final db = inMemoryDatabase();
  final lyrics = Directory.systemTemp.createTempSync('sfplay-lyrics');

  /// What the phone had when the new queue came in.
  ({bool areEffectsOn, double speed, double pitch, bool isEqualizerOn})? atStart;
  late final _Player player = _Player(
    () => atStart = (
      areEffectsOn: effects.effects.isOn,
      speed: player.speed,
      pitch: player.pitchSemitones,
      isEqualizerOn: sound.state.activeOutput!.sound.isEqOn,
    ),
  );
  late final ProviderContainer container;

  EffectsController get controller => container.read(effectsProvider.notifier);
  SpeedPitch get speedPitch => container.read(speedPitchProvider);
  bool get areEffectsOn => container.read(effectsProvider).effects.isOn;
  String get playingTitle => player.queue[player.state.currentIndex].title;

  bool get isEqualizerOn => sound.state.activeOutput!.sound.isEqOn;

  Future<void> start() async {
    usePhoneWindow(tester);
    const settings = AppSettings(isOnboardingFinished: true);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      player.dispose();
      effects.dispose();
      sound.dispose();
      await tester.runAsync(db.close);
      lyrics.deleteSync(recursive: true);
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...appOverrides(
            StartupValues(
              store: InMemorySettingsStore({'onboardingFinished': true}),
              settings: settings,
              tuning: const Tuning(),
            ),
          ),
          databaseProvider.overrideWithValue(db),
          libraryServiceProvider.overrideWithValue(library),
          playerServiceProvider.overrideWithValue(player),
          effectsServiceProvider.overrideWithValue(effects),
          soundServiceProvider.overrideWithValue(sound),
          systemServiceProvider.overrideWithValue(FakeSystemService()),
          contrastServiceProvider.overrideWithValue(FakeContrastService()),
          carServiceProvider.overrideWithValue(FakeCarService()),
          chordServiceProvider.overrideWithValue(FakeChordService()),
          songTrashServiceProvider.overrideWithValue(FakeSongTrashService()),
          libraryChordsServiceProvider.overrideWithValue(FakeLibraryChordsService()),
          automaticBackupServiceProvider.overrideWithValue(FakeAutomaticBackupService()),
          playbackSettingsServiceProvider.overrideWithValue(FakePlaybackSettingsService()),
          analysisJobServiceProvider.overrideWithValue(FakeAnalysisJobService()),
          searchOnTestThread,
          searchFactsOnTestThread,
          lyricsCacheFolderProvider.overrideWithValue(() async => lyrics),
        ],
        child: const MusicPlayerApp(),
      ),
    );
    await settle();
    container = ProviderScope.containerOf(tester.element(find.byType(Navigator).first));
    // The user looks for songs in the Music folder.
    unawaited(
      library.listMusicFolders().then(
        (listed) => container.read(musicFolderChoicesProvider).save(listed, {musicRoot}),
      ),
    );
    await settle();
    library.songs = [songRecord(1), songRecord(_newFile, title: 'Paper Lanterns (Edited)')];
  }

  Future<void> setSpeedPitch(SpeedPitch value) async {
    unawaited(container.read(speedPitchProvider.notifier).change(value));
    await settle();
  }

  Future<void> settle() async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> play({bool hasEqualizer = false, int? mediaStoreId = _newFile}) async {
    unawaited(
      container
          .read(songFilePlayProvider)
          .play(
            SongFileSaved(
              fileName: 'Paper Lanterns (Edited).mp3',
              bytes: 9000000,
              mediaStoreId: mediaStoreId,
              isFolderKnown: true,
              hasEqualizer: hasEqualizer,
            ),
          ),
    );
    await settle();
  }

  Future<void> undo() async {
    await tester.tap(find.text('Undo'));
    await settle();
  }

  void expectAllOff() {
    expect(areEffectsOn, isFalse);
    expect(speedPitch.isNormal, isTrue);
  }
}

void main() {
  setUpAll(loadAppFonts);
  setUp(rootBundle.clear);

  Future<_App> startApp(
    WidgetTester tester, {
    List<SoundOutput>? outputs,
    String activeOutputId = SoundOutput.phoneId,
  }) async {
    final app = _App(tester, outputs: outputs, activeOutputId: activeOutputId);
    await app.start();
    return app;
  }

  group('Play', () {
    testWidgets('scans for the file, and nothing old is on when it starts', (tester) async {
      final app = await startApp(tester);
      await app.setSpeedPitch(_ownBoth);
      app.controller.pickSound('slowed');
      await app.settle();
      expect((app.areEffectsOn, app.speedPitch.isNormal, app.isEqualizerOn), (true, false, true));

      await app.play(hasEqualizer: true);
      expect(app.playingTitle, 'Paper Lanterns (Edited)');
      expect(app.atStart!.areEffectsOn, isFalse);
      expect((app.atStart!.speed, app.atStart!.pitch), (1, 0));
      expect(app.atStart!.isEqualizerOn, isFalse);
      expect(find.byType(NowPlayingPage), findsOneWidget);
      expect(find.text(_allOff), findsOneWidget);
    });

    testWidgets('a file that is not there after a scan: says so, and all stays on', (tester) async {
      final app = await startApp(tester);
      app.controller.pickSound('slowed');
      await app.settle();
      final before = app.speedPitch;
      await app.play(hasEqualizer: true, mediaStoreId: 901);
      expect(find.text('Couldn’t play this song.'), findsOneWidget);
      expect((app.areEffectsOn, app.isEqualizerOn), (true, true));
      expect(app.speedPitch, before);
      expect(app.atStart, isNull);
      expect(find.byType(NowPlayingPage), findsNothing);
    });

    testWidgets('the equalizer stays on when it is not in the file', (tester) async {
      final app = await startApp(tester);
      app.controller.toggle(SoundEffect.reverb);
      await app.play();
      expect(app.isEqualizerOn, isTrue);
      expect(app.sound.saved, isEmpty);
      expect(find.text(_effectsOff), findsOneWidget);
    });

    testWidgets('only a speed or pitch: the message says that', (tester) async {
      final app = await startApp(tester);
      await app.setSpeedPitch(_ownPitch);
      await app.play();
      app.expectAllOff();
      expect(find.text(_speedNormal), findsOneWidget);
    });

    testWidgets('a speed or pitch, and the equalizer', (tester) async {
      final app = await startApp(tester);
      await app.setSpeedPitch(_ownPitch);
      await app.play(hasEqualizer: true);
      expect(find.text(_speedNormalEqualizerOff), findsOneWidget);
    });

    testWidgets('only the equalizer', (tester) async {
      final app = await startApp(tester);
      await app.play(hasEqualizer: true);
      expect(app.isEqualizerOn, isFalse);
      expect(find.text(_equalizerOff), findsOneWidget);
    });

    testWidgets('nothing to switch off: no message', (tester) async {
      final app = await startApp(tester, outputs: [_car], activeOutputId: _car.id);
      await app.play(hasEqualizer: true);
      expect(app.playingTitle, 'Paper Lanterns (Edited)');
      expect(find.byType(SnackBar), findsNothing);
      expect(app.sound.saved, isEmpty, reason: 'a flat equalizer changes nothing');
    });
  });

  group('Undo', () {
    testWidgets('brings all of it back, and the new file goes on', (tester) async {
      final app = await startApp(tester);
      await app.setSpeedPitch(_ownBoth);
      app.controller.pickSound('slowed');
      await app.settle();
      final before = app.controller.snapshot;
      await app.play(hasEqualizer: true);
      app.expectAllOff();
      app.container.read(rootNavigatorKeyProvider).currentState!.pop();
      await app.settle();
      expect(find.byType(NowPlayingPage), findsNothing);
      await app.undo();
      expect(app.controller.snapshot, before);
      expect(app.effects.effects.isOn, isTrue);
      expect(app.isEqualizerOn, isTrue);
      expect(app.playingTitle, 'Paper Lanterns (Edited)');
    });

    testWidgets('an own pitch of -3.86 comes back exactly', (tester) async {
      final app = await startApp(tester);
      await app.setSpeedPitch(_ownPitch);
      await app.play();
      await app.undo();
      expect(app.speedPitch, _ownPitch);
    });

    testWidgets('a pitch that follows the speed comes back with it', (tester) async {
      final app = await startApp(tester);
      const record = SpeedPitch(speed: 0.8, pitchSemitones: 2, pitchFollowsSpeed: true);
      await app.setSpeedPitch(record);
      await app.play();
      app.expectAllOff();
      await app.undo();
      expect(app.speedPitch, record);
    });

    testWidgets('1× set over the user’s own speed stays heard', (tester) async {
      final app = await startApp(tester);
      await app.setSpeedPitch(_ownBoth);
      app.controller
        ..toggle(SoundEffect.reverb)
        ..setSoundSpeed(0.85)
        ..setSoundSpeed(1);
      await app.settle();
      final before = app.speedPitch;
      expect((before.speed, before.givenBack.speed), (1, 1.25));
      await app.play();
      expect(app.speedPitch.isNormal, isTrue);
      await app.undo();
      expect(app.speedPitch, before);
    });

    testWidgets('a speed changed since stays, the pitch comes back', (tester) async {
      final app = await startApp(tester);
      await app.setSpeedPitch(_ownBoth);
      await app.play();
      app.controller.setOwnSpeed(1.5);
      await app.undo();
      expect((app.speedPitch.speed, app.speedPitch.pitchSemitones), (1.5, -3.86));
    });

    testWidgets('a pitch changed since stays, the speed comes back', (tester) async {
      final app = await startApp(tester);
      await app.setSpeedPitch(_ownBoth);
      await app.play();
      app.controller.setOwnPitch(3);
      await app.undo();
      expect((app.speedPitch.speed, app.speedPitch.pitchSemitones), (1.25, 3));
    });

    testWidgets('another sound picked since stays as it is', (tester) async {
      final app = await startApp(tester);
      app.controller.pickSound('slowed');
      await app.settle();
      await app.play();
      app.controller.pickSound('nightcore');
      await app.settle();
      final picked = app.controller.snapshot;
      await app.undo();
      expect(app.controller.snapshot, picked);
    });

    testWidgets('effects changed while they were off stay off', (tester) async {
      final app = await startApp(tester);
      app.controller.setAmount(SoundEffect.reverb, 60);
      await app.play();
      app.controller.setAmount(SoundEffect.reverb, 30);
      await app.undo();
      expect(app.areEffectsOn, isFalse);
      expect(app.container.read(effectsProvider).effects.reverb, 30);
    });

    testWidgets('an equalizer changed since keeps the change', (tester) async {
      final app = await startApp(tester);
      await app.play(hasEqualizer: true);
      final output = app.sound.state.activeOutput!;
      await tester.runAsync(
        () => app.sound.save(output.copyWith(sound: output.sound.copyWith(bassDb: 4))),
      );
      await app.undo();
      expect(app.sound.state.activeOutput!.sound.bassDb, 4);
      expect(app.isEqualizerOn, isTrue);
    });

    testWidgets('an equalizer switched on again since is not saved again', (tester) async {
      final app = await startApp(tester);
      await app.play(hasEqualizer: true);
      final output = app.sound.state.activeOutput!;
      await tester.runAsync(
        () => app.sound.save(output.copyWith(sound: output.sound.copyWith(isEqOn: true))),
      );
      await app.undo();
      expect(app.sound.saved, hasLength(2));
    });

    testWidgets('an output forgotten since does not come back', (tester) async {
      final car = _car.copyWith(sound: _car.sound.copyWith(bassDb: 5));
      final app = await startApp(
        tester,
        outputs: [...FakeSoundService.fixedOutputs(), car],
        activeOutputId: car.id,
      );
      await app.play(hasEqualizer: true);
      expect(app.sound.state.outputById(car.id)!.sound.isEqOn, isFalse);
      app.sound.activeOutputId = SoundOutput.phoneId;
      await tester.runAsync(() => app.sound.forget(car.id));
      await app.undo();
      expect(app.sound.state.outputById(car.id), isNull);
      expect(app.isEqualizerOn, isTrue, reason: 'the phone’s own was never switched off');
    });

    testWidgets('an open equalizer page follows', (tester) async {
      final app = await startApp(tester);
      final page = app.container.listen(soundViewModelProvider, (_, _) {});
      addTearDown(page.close);
      bool isOnThere() => page.read().sound!.activeOutput!.sound.isEqOn;
      await app.settle();
      expect(isOnThere(), isTrue);
      await app.play(hasEqualizer: true);
      expect(isOnThere(), isFalse);
      await app.undo();
      expect(isOnThere(), isTrue);
    });
  });
}
