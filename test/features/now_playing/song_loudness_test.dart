import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/now_playing/song_loudness.dart';
import 'package:music_player/features/now_playing/song_loudness_row.dart';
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
final _verySoft = _louder.copyWith(loudnessLufs: -27.3, gainDb: 10, missingDb: 3.3);
final _unmeasured = _louder.copyWith(loudnessLufs: -14, origin: LoudnessOrigin.assumed, gainDb: 0);

/// Song info's "Loudness" row: its words for every state, and that it follows the player.
void main() {
  setUpAll(loadAppFonts);
  final l10n = AppLocalizationsEn();

  List<String> words(LevelledSong song, {bool isUnmeasurable = false}) {
    final loudness = SongLoudness(song, isUnmeasurable: isUnmeasurable);
    return [loudness.value(l10n), ...loudness.notes(l10n)];
  }

  test('measured: louder, quieter, and already on target', () {
    expect(words(_louder), ['−22.5 LUFS, played 8.5 dB louder']);
    expect(words(_louder.copyWith(loudnessLufs: -9.2, gainDb: -4.8)), [
      '−9.2 LUFS, played 4.8 dB quieter',
    ]);
    expect(words(_louder.copyWith(loudnessLufs: -14.02, gainDb: 0.02)), [
      '−14 LUFS, played as it is',
      'It is already as loud as your target.',
    ]);
  });

  test('a song at the limit says how far from the target it stays', () {
    expect(words(_verySoft), [
      '−27.3 LUFS, played 10 dB louder',
      'Suzu turns a song up by 10 dB at most, so this one stays 3.3 dB softer than your target '
          'of −14 LUFS.',
    ]);
    expect(words(_louder.copyWith(loudnessLufs: 9, gainDb: -20, missingDb: -3)), [
      '9 LUFS, played 20 dB quieter',
      'Suzu turns a song down by 20 dB at most, so this one stays 3 dB louder than your target '
          'of −14 LUFS.',
    ]);
  });

  test('levelling off names the output in use', () {
    final off = _louder.copyWith(isLevellingOn: false, gainDb: 0);
    expect(words(off), [
      '−22.5 LUFS, played as it is',
      'Loudness levelling is off for Phone speaker.',
    ]);
    expect(
      words(off.copyWith(outputKind: SoundOutputKind.bluetooth, outputName: 'Made-Up Buds')).last,
      'Loudness levelling is off for Made-Up Buds.',
    );
  });

  test('not measured yet: what the player does until then', () {
    const later = 'Suzu measures it when it analyses the song.';
    expect(words(_unmeasured), ['Not measured yet', later, 'Now it is played as it is.']);
    expect(
      words(_unmeasured.copyWith(gainDb: 3)).last,
      'Now it is played 3 dB louder, as if it were −14 LUFS.',
    );
    expect(
      words(_unmeasured.copyWith(gainDb: -4)).last,
      'Now it is played 4 dB quieter, as if it were −14 LUFS.',
    );
    expect(words(_unmeasured.copyWith(isLevellingOn: false)), [
      'Not measured yet',
      later,
      'Loudness levelling is off for Phone speaker.',
    ]);
    expect(words(_unmeasured, isUnmeasurable: true), [
      'Can’t be measured',
      'The song is silent or too short.',
      'Now it is played as it is.',
    ]);
  });

  test('a ReplayGain tag, and a song measured while it plays', () {
    expect(words(_louder.copyWith(origin: LoudnessOrigin.tag)), [
      '−22.5 LUFS, played 8.5 dB louder',
      'From the file’s ReplayGain tag, a loudness value saved inside the file.',
    ]);
    expect(
      words(_louder.copyWith(isFromNextStart: true)).last,
      'This starts the next time you play the song.',
    );
  });

  test('follows the player, for a song that is not playing', () async {
    final (db, ids) = await nowPlayingDatabase();
    final sound = FakeSoundService()..levelledSongs[ids[3]] = _louder;
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        libraryServiceProvider.overrideWithValue(FakeLibraryService()),
        soundServiceProvider.overrideWithValue(sound),
      ],
    );
    addTearDown(() async {
      container.dispose();
      sound.dispose();
      await db.close();
    });
    final shown = <String?>[];
    container.listen(songLoudnessProvider(ids[3]), (_, next) => shown.add(next.value?.value(l10n)));
    await container.read(songLoudnessProvider(ids[3]).future);
    sound.setLevelledSong(ids[3], _louder.copyWith(isLevellingOn: false, gainDb: 0));
    await pumpEventQueue();
    await container.read(songLoudnessProvider(ids[3]).future);
    // The old words stay until the new answer is there: the row never blinks away.
    expect(shown.toSet(), {'−22.5 LUFS, played 8.5 dB louder', '−22.5 LUFS, played as it is'});
    expect(shown.last, '−22.5 LUFS, played as it is');

    // A file the phone can't read has no row.
    expect(await container.read(songLoudnessProvider(ids[4]).future), isNull);
  });

  for (final variant in themeVariants) {
    testWidgets('the row fits (${variant.name})', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        themedApp(
          SingleChildScrollView(child: SongLoudnessRow(loudness: SongLoudness(_verySoft))),
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      expect(find.text('Loudness'), findsOneWidget);
      expect(find.text('−27.3 LUFS, played 10 dB louder'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
