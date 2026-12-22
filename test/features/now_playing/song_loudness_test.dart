import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/now_playing/now_playing_host.dart';
import 'package:music_player/features/now_playing/song_loudness.dart';
import 'package:music_player/features/now_playing/song_loudness_card.dart';
import 'package:music_player/features/now_playing/song_loudness_scale.dart';
import 'package:music_player/features/now_playing/song_loudness_wording.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import 'now_playing_test_kit.dart';

const _louder = LevelledSong(
  loudnessLufs: -22.5,
  origin: LoudnessOrigin.measured,
  isLevellingOn: true,
  targetLufs: -14,
  gainDb: 8.5,
  missingDb: 0,
  isFromNextStart: false,
  outputKind: SoundOutputKind.phoneSpeaker,
  outputName: '',
);
final _quieter = _louder.copyWith(loudnessLufs: -9.2, gainDb: -4.8);
final _veryQuiet = _louder.copyWith(loudnessLufs: -27.5, gainDb: 10, missingDb: 3.5);
final _veryLoud = _louder.copyWith(loudnessLufs: 9, gainDb: -20, missingDb: -3);
final _onTarget = _louder.copyWith(loudnessLufs: -14.02, gainDb: 0.02);
final _off = _louder.copyWith(isLevellingOn: false, gainDb: 0);
final _unmeasured = _louder.copyWith(
  loudnessLufs: -14,
  origin: LoudnessOrigin.notMeasuredYet,
  gainDb: 0,
);

/// Song info's "Loudness" card: its words for every state, its look, and that it follows the player.
void main() {
  setUpAll(loadAppFonts);
  final l10n = AppLocalizationsEn();

  SongLoudnessWording wordingOf(LevelledSong song) =>
      SongLoudnessWording(l10n, song, targetsLufs: const [-18, -14, -11]);
  (String, String) words(LevelledSong song) {
    final wording = wordingOf(song);
    for (final part in wording.sentence.strongParts) {
      expect(wording.sentence.text, contains(part));
    }
    return (wording.value, wording.sentence.text);
  }

  test('measured: louder, quieter, and already on target', () {
    expect(words(_louder), (
      '−22.5 LUFS',
      'Loudness levelling makes it 8.5 dB louder on Phone speaker, to reach your target of '
          '−14 LUFS (Normal).',
    ));
    expect(words(_quieter), (
      '−9.2 LUFS',
      'Loudness levelling makes it 4.8 dB quieter on Phone speaker, to reach your target of '
          '−14 LUFS (Normal).',
    ));
    expect(words(_onTarget), (
      '−14 LUFS',
      'Already at your target of −14 LUFS (Normal), so loudness levelling leaves it as it is.',
    ));
    expect(wordingOf(_louder).sentence.strongParts, ['8.5 dB louder']);
    expect(wordingOf(_louder).nextStartNote, isNull);
    expect(wordingOf(_louder).scaleKeyAfter, 'After levelling');
  });

  test('a song at the limit says how far from the target it stays', () {
    expect(words(_veryQuiet), (
      '−27.5 LUFS',
      'Loudness levelling makes it 10 dB louder on Phone speaker, the most Suzu adds. It stays '
          '3.5 dB quieter than your target of −14 LUFS (Normal).',
    ));
    expect(words(_veryLoud), (
      '+9 LUFS',
      'Loudness levelling makes it 20 dB quieter on Phone speaker, the most Suzu takes away. It '
          'stays 3 dB louder than your target of −14 LUFS (Normal).',
    ));
    expect(wordingOf(_veryQuiet).sentence.strongParts, ['10 dB louder', '3.5 dB quieter']);
  });

  test('a loudness just below or above 0 has no sign', () {
    expect(words(_louder.copyWith(loudnessLufs: -0.04)).$1, '0 LUFS');
    expect(words(_louder.copyWith(loudnessLufs: 0.04)).$1, '0 LUFS');
    expect(words(_louder.copyWith(loudnessLufs: -0.1)).$1, '−0.1 LUFS');
  });

  test('levelling off names the output in use', () {
    expect(words(_off), (
      '−22.5 LUFS',
      'Loudness levelling is off for Phone speaker, so it doesn’t change this song.',
    ));
    expect(
      words(_off.copyWith(outputKind: SoundOutputKind.bluetooth, outputName: 'Made-Up Buds')).$2,
      'Loudness levelling is off for Made-Up Buds, so it doesn’t change this song.',
    );
  });

  test('no loudness: why, and what levelling does then', () {
    const reasons = {
      LoudnessOrigin.notMeasuredYet: (
        'Not measured yet',
        'Suzu measures it when it analyses the song. Until then',
        'Suzu measures it when it analyses the song.',
      ),
      LoudnessOrigin.silentOrTooShort: (
        'Can’t be measured',
        'This song is silent or too short to measure, so',
        'This song is silent or too short to measure.',
      ),
      LoudnessOrigin.analysisFailed: (
        'Can’t be measured',
        'Suzu couldn’t analyse this song, so',
        'Suzu couldn’t analyse this song.',
      ),
    };
    for (final MapEntry(key: origin, value: (value, why, whyAlone)) in reasons.entries) {
      final song = _unmeasured.copyWith(origin: origin);
      expect(words(song), (value, '$why loudness levelling leaves it as it is.'));
      expect(wordingOf(song).unitNote, isNull, reason: 'LUFS is not on the card');
      expect(words(song.copyWith(targetLufs: -11, gainDb: 3)), (
        value,
        '$why loudness levelling makes it 3 dB louder, as if it were −14 LUFS.',
      ));
      expect(words(song.copyWith(targetLufs: -18, gainDb: -4)), (
        value,
        '$why loudness levelling makes it 4 dB quieter, as if it were −14 LUFS.',
      ));
      expect(words(song.copyWith(isLevellingOn: false)), (
        value,
        '$whyAlone Loudness levelling is off for Phone speaker, so it doesn’t change this song.',
      ));
    }
  });

  test('a song measured while it is in the player', () {
    final wording = wordingOf(_louder.copyWith(isFromNextStart: true));
    expect(
      wording.sentence.text,
      'Loudness levelling will make it 8.5 dB louder on Phone speaker, to reach your target of '
      '−14 LUFS (Normal).',
    );
    expect(wording.nextStartNote, 'This starts the next time you play the song.');
    expect(wording.scaleKeyAfter, 'After levelling, from the next play');
  });

  group('the provider', () {
    late AppDatabase db;
    late List<int> ids;
    late FakeSoundService sound;
    late ProviderContainer container;

    setUp(() async {
      (db, ids) = await nowPlayingDatabase();
      sound = FakeSoundService();
      container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          libraryServiceProvider.overrideWithValue(FakeLibraryService()),
          soundServiceProvider.overrideWithValue(sound),
        ],
      );
    });
    tearDown(() async {
      container.dispose();
      sound.dispose();
      await db.close();
    });

    test('follows the player, for a song that is not playing', () async {
      sound.levelledSongs[ids[3]] = _louder;
      final shown = <LevelledSong?>[];
      container.listen(songLoudnessProvider(ids[3]), (_, next) => shown.add(next.value));
      await container.read(songLoudnessProvider(ids[3]).future);
      sound.setLevelledSong(ids[3], _off);
      await pumpEventQueue();
      await container.read(songLoudnessProvider(ids[3]).future);
      // The old answer stays until the new one is there: the card never blinks away.
      expect(shown.skipWhile((song) => song == null).toSet(), {_louder, _off});
      expect(shown.last, _off);

      // A file the phone can't read has no card.
      expect(await container.read(songLoudnessProvider(ids[4]).future), isNull);
    });

    test('other songs being analysed do not read the file again', () async {
      sound.levelledSongs[ids[3]] = _unmeasured;
      container.listen(songLoudnessProvider(ids[3]), (_, _) {});
      await container.read(songLoudnessProvider(ids[3]).future);
      expect(sound.levelledSongCalls, 1);

      // Another song is measured, and its result is saved.
      sound.setLevelledSong(ids[4], _louder, mediaStoreId: 5);
      await db.analysisQueries.updateAll({
        ids[4]: const SongAnalysisCompanion(loudnessVersion: Value(1), loudnessLufs: Value(-9.5)),
      });
      await pumpEventQueue();
      expect(sound.levelledSongCalls, 1);

      sound.setLevelledSong(ids[3], _louder, mediaStoreId: 4);
      await pumpEventQueue();
      expect(await container.read(songLoudnessProvider(ids[3]).future), _louder);
      expect(sound.levelledSongCalls, 2);

      // Its file changed: the tag may be another one.
      await container.read(libraryRepositoryProvider).updateSongRows({
        ids[3]: const SongsCompanion(dateModifiedSec: Value(1999999999)),
      });
      await pumpEventQueue();
      await container.read(songLoudnessProvider(ids[3]).future);
      expect(sound.levelledSongCalls, 3);
    });

    test('a failed analysis of a very short song means it is too short', () async {
      final failed = _unmeasured.copyWith(origin: LoudnessOrigin.analysisFailed);
      sound.levelledSongs[ids[3]] = failed;
      sound.levelledSongs[ids[4]] = failed;
      await container.read(libraryRepositoryProvider).updateSongRows({
        ids[3]: const SongsCompanion(durationMs: Value(1500)),
      });
      final short = await container.read(songLoudnessProvider(ids[3]).future);
      final long = await container.read(songLoudnessProvider(ids[4]).future);
      expect(short!.origin, LoudnessOrigin.silentOrTooShort);
      expect(long!.origin, LoudnessOrigin.analysisFailed);
    });
  });

  group('the card', () {
    final states = {
      'louder': _louder.copyWith(origin: LoudnessOrigin.tag),
      'quieter': _quieter,
      'very quiet': _veryQuiet.copyWith(isFromNextStart: true),
      'very loud': _veryLoud,
      'on target': _onTarget,
      'off': _off,
      'not measured': _unmeasured.copyWith(gainDb: 3, targetLufs: -11),
      'silent': _unmeasured.copyWith(origin: LoudnessOrigin.silentOrTooShort),
    };
    Widget card(LevelledSong? song, {bool isMeasured = true}) =>
        SongLoudnessCard(song: song, isMeasured: isMeasured);
    Widget host(Widget child, RecordingNowPlayingHost host) =>
        ProviderScope(overrides: [nowPlayingHostProvider.overrideWithValue(host)], child: child);

    for (final variant in themeVariants) {
      testWidgets('every state fits a narrow phone (${variant.name})', (tester) async {
        usePhoneWindow(tester, size: const Size(320, 6000));
        await tester.pumpWidget(
          host(
            themedApp(
              Column(
                spacing: 12,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [for (final song in states.values) card(song)],
              ),
              brightness: variant.brightness,
              textScale: variant.textScale,
            ),
            RecordingNowPlayingHost(),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Loudness'), findsNWidgets(states.length));
        expect(find.byType(SongLoudnessScale), findsNWidgets(states.length - 2));
        expect(find.text('From the file’s ReplayGain tag'), findsOneWidget);
        await expectAccessibleTapTargets(tester);
      });
    }

    for (final brightness in Brightness.values) {
      testWidgets('its look (${brightness.name})', (tester) async {
        usePhoneWindow(tester, size: const Size(360, 2360));
        await tester.pumpWidget(
          host(
            themedApp(
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  spacing: 12,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [for (final song in states.values) card(song)],
                ),
              ),
              brightness: brightness,
            ),
            RecordingNowPlayingHost(),
          ),
        );
        await expectLater(
          find.byType(Scaffold),
          matchesGoldenFile('goldens/song_loudness_${brightness.name}.png'),
        );
      });
    }

    testWidgets('screen readers hear the sentence and the link, not the scale', (tester) async {
      final semantics = tester.ensureSemantics();
      usePhoneWindow(tester);
      final recording = RecordingNowPlayingHost();
      await tester.pumpWidget(host(themedApp(card(_louder)), recording));
      expect(
        find.bySemanticsLabel(RegExp(r'^Loudness\n−22\.5 LUFS\nLoudness levelling makes it')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp('After levelling|Your target')), findsNothing);
      await tester.tap(find.text('Loudness levelling settings'));
      expect(recording.openLevellingCount, 1);
      semantics.dispose();
    });

    testWidgets('keeps its height when the answer comes', (tester) async {
      final semantics = tester.ensureSemantics();
      usePhoneWindow(tester);
      for (final (song, isMeasured) in [(_louder, true), (_quieter, true), (_unmeasured, false)]) {
        await tester.pumpWidget(
          host(
            themedApp(Center(child: card(null, isMeasured: isMeasured))),
            RecordingNowPlayingHost(),
          ),
        );
        final before = tester.getSize(find.byType(SongLoudnessCard));
        expect(find.bySemanticsLabel(RegExp('LUFS|measured')), findsNothing);
        await tester.pumpWidget(
          host(
            themedApp(Center(child: card(song, isMeasured: isMeasured))),
            RecordingNowPlayingHost(),
          ),
        );
        expect(tester.getSize(find.byType(SongLoudnessCard)), before);
      }
      semantics.dispose();
    });
  });
}
