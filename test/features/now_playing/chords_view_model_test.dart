import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/chord_shapes.dart';
import 'package:music_player/data/chords/chords_settings.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/now_playing/chords/chord_analysis_controller.dart';
import 'package:music_player/features/now_playing/chords/chords_view_model.dart';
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
  final seen = <ChordsViewState?>[];

  setUp(() async {
    final (database, ids) = await nowPlayingDatabase(analysed: const []);
    db = database;
    songId = ids.first;
    service = FakeChordService();
    seen.clear();
    container = ProviderContainer(
      overrides: [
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
  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 50));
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

  test('each model keeps its own result', () async {
    await analyse();
    service.finish(songId, _chords());
    await settle();
    await container
        .read(chordsSettingsProvider.notifier)
        .change((settings) => settings.copyWith(model: ChordModel.detailed));
    await settle();
    expect(view(), isA<ChordsNotAnalysed>());
    await analyse(ChordModel.detailed);
    service.finish(songId, _chords(model: ChordModel.detailed));
    await settle();
    expect(view(), isA<ChordsReady>());
    expect(await db.select(db.songChordResults).get(), hasLength(2));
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
      expect(first.read(chordsSettingsProvider).isOn, isFalse);
      final controller = first.read(chordsSettingsProvider.notifier);
      await controller.change((s) => s.withCapo(2));
      await controller.change((s) => s.copyWith(instrument: ChordInstrument.ukulele).withCapo(99));
      await controller.change((s) => s.copyWith(style: ChordStyle.cards, isOn: true));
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
