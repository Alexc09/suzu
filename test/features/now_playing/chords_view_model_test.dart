import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/clock.dart';
import 'package:music_player/data/chords/chord_shapes.dart';
import 'package:music_player/data/chords/chords_repository.dart';
import 'package:music_player/data/chords/chords_settings.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart' hide clockProvider;
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/now_playing/chords/chord_analysis_controller.dart';
import 'package:music_player/features/now_playing/chords/chords_view_model.dart';
import 'package:music_player/features/now_playing/chords/song_chord_choice.dart';
import 'package:music_player/platform/artwork_cache.dart';
import 'package:music_player/platform/fake_chord_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import 'now_playing_test_kit.dart';

const _cMajor = SongChord(start: Duration.zero, end: Duration(seconds: 9), rootPitchClass: 0);

SongChords _chords({
  ChordModel model = ChordModel.fast,
  List<SongChord> chords = const [_cMajor],
}) => SongChords(model: model, chords: chords);

void main() {
  late AppDatabase db;
  late int songId;
  late FakeChordService service;
  late ProviderContainer container;
  late FixedClock clock;
  final seen = <ChordsViewState?>[];

  setUp(() async {
    final (database, ids) = await nowPlayingDatabase(analysed: const []);
    db = database;
    songId = ids.first;
    service = FakeChordService();
    seen.clear();
    clock = FixedClock(DateTime(2026, 12, 24, 9));
    container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(clock),
        databaseProvider.overrideWithValue(db),
        chordServiceProvider.overrideWithValue(service),
        artworkProvider.overrideWith((ref, key) async => null),
      ],
    );
    container.listen(chordsViewProvider(songId), (_, next) => seen.add(next));
  });

  tearDown(() async {
    container.dispose();
    await service.dispose();
    await db.close();
  });

  ChordsViewState? view() => container.read(chordsViewProvider(songId));

  /// Waits for the work itself, not for a time, so a busy computer can't make it fail: the database
  /// answers in order, and each round lets what waited for an answer take its next step.
  Future<void> settle() async {
    for (var round = 0; round < 30; round++) {
      await db.customSelect('SELECT 1').get();
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<void> analyse([ChordModel model = ChordModel.fast]) =>
      container.read(chordAnalysisProvider.notifier).analyse(songId, model);

  test('not analysed until asked; progress; then the saved chords, without a step back', () async {
    await settle();
    expect(view(), isA<ChordsNotAnalysed>());
    expect(service.started, isEmpty);

    await analyse();
    await analyse();
    expect(service.started, hasLength(1));
    expect(service.started.single.uri, startsWith('content://media/'));
    service.sendProgress(songId, 0.4);
    expect(view(), const ChordsAnalysing(0.4));

    seen.clear();
    service.finish(songId, _chords());
    await settle();
    expect(view(), isA<ChordsReady>());
    expect(seen.whereType<ChordsNotAnalysed>(), isEmpty);
  });

  test('a failure can be tried again; a song without chords says so', () async {
    await analyse();
    service.fail(songId);
    await settle();
    expect(view(), isA<ChordsFailed>());
    await analyse();
    expect(service.started, hasLength(2));
    service.finish(songId, _chords(chords: const []));
    await settle();
    expect(view(), isA<NoChordsDetected>());
  });

  SongChordChoice choice([int? id]) => container.read(songChordChoiceProvider(id ?? songId))!;
  SongChordActions actions() => container.read(songChordActionsProvider);
  Future<void> setModel(ChordModel model) async {
    await container.read(chordsSettingsProvider.notifier).change((s) => s.copyWith(model: model));
    await settle();
  }

  Future<void> finish(ChordModel model) async {
    service.finish(songId, _chords(model: model));
    await settle();
  }

  test('a first analysis uses only the wanted model', () async {
    await setModel(ChordModel.detailed);
    await actions().open(songId);
    expect(service.started.map((job) => job.model), [ChordModel.detailed]);
    service.sendProgress(songId, 0.4, model: ChordModel.detailed);
    expect(view(), const ChordsAnalysing(0.4, model: ChordModel.detailed));
    await finish(ChordModel.detailed);
    expect(view(), isA<ChordsReady>());
    expect(choice().shown, ChordModel.detailed);
    expect(service.started, hasLength(1));
  });

  test('Fast stays while Detailed works; both are kept and switching starts nothing', () async {
    await actions().open(songId);
    await finish(ChordModel.fast);
    await setModel(ChordModel.detailed);
    expect(service.started, hasLength(1), reason: 'the setting starts nothing');
    expect((choice().shown, choice().picked), (ChordModel.fast, ChordModel.fast));
    await setModel(ChordModel.fast);

    await actions().pick(songId, ChordModel.detailed);
    service.sendProgress(songId, 0.42, model: ChordModel.detailed);
    expect((choice().shown, choice().picked), (ChordModel.fast, ChordModel.detailed));
    expect(choice().detailed, (stage: ChordWorkStage.running, progress: 0.42));
    seen.clear();
    await finish(ChordModel.detailed);
    expect(choice().shown, ChordModel.detailed);
    expect(seen, everyElement(isA<ChordsReady>()));

    await actions().pick(songId, ChordModel.fast);
    await settle();
    expect(choice().shown, ChordModel.fast);
    await actions().pick(songId, ChordModel.detailed);
    await settle();
    expect(choice().shown, ChordModel.detailed);
    expect(service.started, hasLength(2));
    expect(service.cancelled, isEmpty);
    expect(await db.select(db.songChordResults).get(), hasLength(2));
  });

  test('Detailed, then Fast, then Detailed: the work goes on where it was, never again', () async {
    await actions().open(songId);
    await finish(ChordModel.fast);
    await actions().pick(songId, ChordModel.detailed);
    service.sendProgress(songId, 0.42, model: ChordModel.detailed);
    await actions().pick(songId, ChordModel.fast);
    await settle();
    expect(service.cancelled, isEmpty);
    expect((choice().shown, choice().picked), (ChordModel.fast, ChordModel.fast));
    service.sendProgress(songId, 0.5, model: ChordModel.detailed);
    await actions().pick(songId, ChordModel.detailed);
    await settle();
    expect(choice().detailed, (stage: ChordWorkStage.running, progress: 0.5));
    expect(service.started, hasLength(2));
    expect(service.isRunning(songId, ChordModel.detailed), isTrue);
  });

  test('Detailed finishes while Fast is picked: saved, and Fast stays on screen', () async {
    await actions().open(songId);
    await finish(ChordModel.fast);
    await actions().pick(songId, ChordModel.detailed);
    await actions().pick(songId, ChordModel.fast);
    await finish(ChordModel.detailed);
    expect(await db.select(db.songChordResults).get(), hasLength(2));
    expect((choice().shown, choice().picked), (ChordModel.fast, ChordModel.fast));
    expect(await container.read(chordsRepositoryProvider).pickOf(songId), ChordModel.fast);
    await actions().pick(songId, ChordModel.detailed);
    await settle();
    expect(choice().shown, ChordModel.detailed);
    expect(service.started, hasLength(2));
  });

  test('the setting Fast stops nothing; Detailed shows its work; a second song waits', () async {
    final other = (await db.select(db.songs).get()).map((song) => song.id).last;
    container.listen(songChordChoiceProvider(other), (_, _) {});
    await setModel(ChordModel.detailed);
    await actions().pick(songId, ChordModel.detailed);
    await actions().open(other);
    expect(choice().detailed.stage, ChordWorkStage.running);
    expect(choice(other).detailed.stage, ChordWorkStage.waiting);
    await setModel(ChordModel.fast);
    await settle();
    expect(service.cancelled, isEmpty);
    expect(choice().detailed.stage, ChordWorkStage.running);
    expect(choice(other).wanted, ChordModel.fast);
    expect(choice(other).shownWorkOf(ChordModel.detailed).stage, ChordWorkStage.waiting);
    expect(
      container.read(chordsViewProvider(other)),
      const ChordsAnalysing(0, model: ChordModel.detailed, isWaiting: true),
    );

    // "Use Fast for this song": Fast takes seconds, so it does not wait for Detailed.
    await actions().pick(other, ChordModel.fast);
    expect(choice(other).fast.stage, ChordWorkStage.running);
    expect(choice().detailed.stage, ChordWorkStage.waiting);
  });

  test(
    'Detailed of one song, then Fast of another: Detailed waits with its progress, then goes on',
    () async {
      final other = (await db.select(db.songs).get()).map((song) => song.id).last;
      container.listen(songChordChoiceProvider(other), (_, _) {});
      await actions().pick(songId, ChordModel.detailed);
      service.sendProgress(songId, 0.4, model: ChordModel.detailed);
      await actions().pick(other, ChordModel.fast);
      expect(choice(other).fast.stage, ChordWorkStage.running);
      expect(choice().detailed, (stage: ChordWorkStage.waiting, progress: 0.4));

      service.finish(other, _chords());
      await settle();
      expect(choice().detailed, (stage: ChordWorkStage.running, progress: 0.4));
      expect(service.cancelled, isEmpty);
    },
  );

  test('opening the chords brings Detailed when it is wanted and only Fast is there', () async {
    await actions().open(songId);
    await finish(ChordModel.fast);
    await setModel(ChordModel.detailed);
    await actions().returnFromSettings(songId);
    expect(service.started.last.model, ChordModel.detailed);
    expect(choice().shown, ChordModel.fast);
    service.fail(songId, model: ChordModel.detailed);
    await settle();
    await actions().open(songId);
    expect(service.started, hasLength(2), reason: 'not after a failure');

    await actions().pick(songId, ChordModel.fast);
    await actions().open(songId);
    expect(service.started, hasLength(2), reason: 'the song has its own pick');
  });

  test(
    'Use Fast for this song: Fast runs and is the pick; Detailed goes on and is saved',
    () async {
      await setModel(ChordModel.detailed);
      await actions().returnFromSettings(songId);
      expect(service.started, isEmpty, reason: 'a song without chords waits for the user');
      await actions().open(songId);
      service.sendProgress(songId, 0.3, model: ChordModel.detailed);
      await actions().pick(songId, ChordModel.fast);
      await settle();
      expect(service.cancelled, isEmpty);
      expect(view(), const ChordsAnalysing(0));
      await finish(ChordModel.fast);
      expect((choice().shown, choice().wanted), (ChordModel.fast, ChordModel.fast));
      expect(choice().detailed, (stage: ChordWorkStage.running, progress: 0.3));
      await finish(ChordModel.detailed);
      expect((choice().shown, choice().wanted), (ChordModel.fast, ChordModel.fast));
      expect(choice().detailed.stage, ChordWorkStage.ready);
    },
  );

  test('Stop while Detailed runs behind the fast chords: they stay and are the pick', () async {
    await actions().open(songId);
    await finish(ChordModel.fast);
    await actions().pick(songId, ChordModel.detailed);
    service.sendProgress(songId, 0.3, model: ChordModel.detailed);
    await actions().stop(songId);
    await settle();
    expect(service.cancelled, [songId]);
    expect(view(), isA<ChordsReady>());
    expect((choice().shown, choice().wanted), (ChordModel.fast, ChordModel.fast));

    service.sendProgress(songId, 0.31, model: ChordModel.detailed);
    expect(choice().detailed.stage, ChordWorkStage.stopped, reason: 'sent before the stop');
    await actions().open(songId);
    expect(service.started, hasLength(2), reason: 'only the user starts it again');
    await actions().pick(songId, ChordModel.detailed);
    expect(service.started, hasLength(3));
    expect(choice().detailed, (stage: ChordWorkStage.running, progress: 0));
    await finish(ChordModel.detailed);
    expect(choice().shown, ChordModel.detailed);
  });

  test('Stop of a song without chords: "Analyse song", also when the chords open again', () async {
    await setModel(ChordModel.detailed);
    await actions().open(songId);
    await actions().stop(songId);
    await settle();
    expect(view(), const ChordsNotAnalysed(stopped: ChordModel.detailed));
    await actions().open(songId);
    expect(service.started, hasLength(1));
    await actions().analyse(songId);
    expect(service.started, hasLength(2));
    expect(service.started.last.model, ChordModel.detailed);
  });

  test('Stop right after the start: the phone never begins', () async {
    final started = analyse(ChordModel.detailed);
    await container.read(chordAnalysisProvider.notifier).stop(songId);
    await started;
    await settle();
    expect(service.isRunning(songId, ChordModel.detailed), isFalse);
    expect(choice().detailed.stage, ChordWorkStage.stopped);
  });

  test('the time left counts only the time this song was worked on', () async {
    final detailed = (songId: songId, model: ChordModel.detailed);
    Duration? left() => container.read(chordTimeLeftProvider(detailed));
    void step(double progress, Duration later, {ChordModel model = ChordModel.detailed}) {
      clock.time = clock.time.add(later);
      service.sendProgress(songId, progress, model: model);
    }

    container.listen(chordTimeLeftProvider(detailed), (_, _) {});
    await analyse(ChordModel.detailed);
    step(0.10, const Duration(minutes: 1));
    expect(left(), isNull, reason: 'the first step also reads the file');
    step(0.11, const Duration(seconds: 30));
    expect(left(), isNull, reason: 'one step says little');
    step(0.20, const Duration(seconds: 270));
    expect(left()!.inSeconds, closeTo(40 * 60, 1));
    // Fast goes first for ten minutes; the detailed work was paused.
    step(0.50, const Duration(minutes: 5), model: ChordModel.fast);
    step(0.21, const Duration(minutes: 5));
    expect(left()!.inSeconds, closeTo(39.5 * 60, 1));
    step(0.31, const Duration(minutes: 5));
    expect(left()!.inSeconds, closeTo(34.5 * 60, 1));
  });

  test('only Detailed fails: the fast chords stay, and it can be tried again', () async {
    await actions().open(songId);
    await finish(ChordModel.fast);
    await actions().pick(songId, ChordModel.detailed);
    service.fail(songId, model: ChordModel.detailed);
    await settle();
    expect(view(), isA<ChordsReady>());
    expect(choice().shownWorkOf(ChordModel.detailed).stage, ChordWorkStage.failed);
    await actions().pick(songId, ChordModel.detailed);
    expect(service.started, hasLength(3));
  });

  test('a song with only detailed chords shows them, and a pick of Fast works Fast out', () async {
    await setModel(ChordModel.detailed);
    await actions().open(songId);
    await finish(ChordModel.detailed);
    await setModel(ChordModel.fast);
    expect((choice().shown, choice().picked), (ChordModel.detailed, ChordModel.detailed));
    await actions().pick(songId, ChordModel.fast);
    expect(choice().picked, ChordModel.fast);
    expect(service.started.last.model, ChordModel.fast);
    await finish(ChordModel.fast);
    expect(choice().shown, ChordModel.fast);
  });

  test('after a failed first analysis only Try again starts it', () async {
    await actions().open(songId);
    service.fail(songId);
    await settle();
    await actions().open(songId);
    expect(service.started, hasLength(1));
    await actions().analyse(songId);
    expect(service.started, hasLength(2));
  });

  test(
    'chords stay when the length of their song becomes known, also during the analysis',
    () async {
      await db.customUpdate('UPDATE songs SET duration_ms = 0', updates: {db.songs});
      await analyse();
      service.finish(songId, _chords());
      await settle();
      expect(view(), isA<ChordsReady>());
      await analyse(ChordModel.detailed);
      await db.songQueries.fillInLengths({songId: 78000});
      await settle();
      expect(view(), isA<ChordsReady>());
      await finish(ChordModel.detailed);
      final saved = await db.select(db.songChordResults).get();
      expect(
        {for (final row in saved) row.model: row.songDurationMs},
        {ChordModel.fast: 78000, ChordModel.detailed: 78000},
      );
    },
  );

  test('chords worked out from the file before a short trim are not saved', () async {
    await analyse();
    await db.customUpdate('UPDATE songs SET duration_ms = duration_ms - 900', updates: {db.songs});
    service.finish(songId, _chords());
    await settle();
    expect(await db.select(db.songChordResults).get(), isEmpty);
    expect(view(), isA<ChordsNotAnalysed>());
    await analyse();
    service.finish(songId, _chords());
    await settle();
    expect(view(), isA<ChordsReady>());
  });

  test('chords of a trimmed song or an older model version no longer count', () async {
    await analyse();
    service.finish(songId, _chords());
    await settle();
    await db.customUpdate(
      'UPDATE song_chord_results SET model_version = 0',
      updates: {db.songChordResults},
    );
    container.invalidate(chordAnalysisProvider);
    await settle();
    expect(view(), isA<ChordsNotAnalysed>());

    await analyse();
    service.finish(songId, _chords());
    await settle();
    expect(view(), isA<ChordsReady>());
    await db.customUpdate('UPDATE songs SET duration_ms = 90000', updates: {db.songs});
    await settle();
    expect(view(), isA<ChordsNotAnalysed>());
  });

  test(
    'the choices are remembered, a capo for each instrument; wrong values are skipped',
    () async {
      final store = InMemorySettingsStore();
      ProviderContainer open() =>
          ProviderContainer(overrides: [sharedSettingsStoreProvider.overrideWithValue(store)]);
      final first = open();
      expect(first.read(chordsSettingsProvider), const ChordsSettings());
      final controller = first.read(chordsSettingsProvider.notifier);
      await controller.change((s) => s.withCapo(2));
      await controller.change((s) => s.copyWith(instrument: ChordInstrument.ukulele).withCapo(99));
      await controller.change((s) => s.copyWith(style: ChordStyle.cards));
      final saved = first.read(chordsSettingsProvider);
      expect((saved.guitarCapo, saved.ukuleleCapo, saved.capo), (2, maxCapoFret, maxCapoFret));
      expect(saved.copyWith(isOverview: true).capo, 0);
      first.dispose();

      await store.write({...await store.read(), 'chords.style': 5});
      final second = open()..read(chordsSettingsProvider);
      await settle();
      expect(second.read(chordsSettingsProvider), saved.copyWith(style: ChordStyle.bigChord));
      second.dispose();
    },
  );
}
