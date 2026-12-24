import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/song_file_wiring.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/settings/unticked_folders_store.dart';
import 'package:music_player/features/song_file/song_file_sheet.dart';
import 'package:music_player/platform/fake_song_file_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  EffectsSummary summary({
    bool isOn = true,
    String? pickedId,
    String? startedFromId,
    List<SoundEffect> effects = const [SoundEffect.reverb],
  }) => EffectsSummary(
    isOn: isOn,
    pickedId: pickedId,
    startedFromId: startedFromId,
    ownName: null,
    speedPitch: SoundSpeedPitch.none,
    effects: effects,
  );
  const normal = SpeedPitch(speed: 1, pitchSemitones: 0);

  test('what is heard now, in words', () {
    const slowed = SpeedPitch(speed: 0.85, pitchSemitones: 0, pitchFollowsSpeed: true);
    expect(
      heardWords(l10n, summary(pickedId: 'slowed'), slowed),
      'Slowed + reverb · speed 0.85× · pitch −2.8\u00A0st',
    );
    expect(
      heardWords(l10n, summary(startedFromId: 'nightcore'), normal),
      '${l10n.effectsNightcore}, changed',
    );
    expect(
      heardWords(l10n, summary(effects: SoundEffect.values.sublist(0, 4)), normal),
      '4 effects',
    );
    expect(heardWords(l10n, summary(), normal), l10n.effectsReverb);
    expect(heardWords(l10n, summary(isOn: false), slowed), 'speed 0.85× · pitch −2.8\u00A0st');
    expect(heardWords(l10n, summary(isOn: false), normal), isEmpty);
  });

  test('a flat equalizer, or one that is off, adds nothing', () {
    const flat = FakeSoundService.flat;
    expect(doesEqualizerChange(null), isFalse);
    expect(doesEqualizerChange(flat), isFalse);
    expect(doesEqualizerChange(flat.copyWith(bassDb: 3)), isTrue);
    expect(doesEqualizerChange(flat.copyWith(bassDb: 3, isEqOn: false)), isFalse);
  });

  testWidgets('it opens for a song of the library, and Close says that saving goes on', (
    tester,
  ) async {
    final db = inMemoryDatabase();
    final files = FakeSongFileService();
    late List<int> songIds;
    await tester.runAsync(
      () async => songIds = await seedSongs(db, [scannedSong(1, title: 'Paper Lanterns')]),
    );
    usePhoneWindow(tester);
    late BuildContext page;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          sharedSettingsStoreProvider.overrideWithValue(
            InMemorySettingsStore({UntickedFoldersStore.untickedKey: <String>[]}),
          ),
          soundServiceProvider.overrideWithValue(FakeSoundService()),
          songFileServiceProvider.overrideWithValue(files),
        ],
        child: themedApp(
          Builder(
            builder: (context) {
              page = context;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    Future<void> open(int songId) async {
      await tester.runAsync(() async {
        openSongFileSheet(page, songId, onPlay: (_) {}).ignore();
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();
    }

    await open(songIds.single + 1);
    expect(find.byType(SongFileSheet), findsNothing);
    await open(songIds.single);
    expect(find.text('Paper Lanterns (Edited)'), findsOneWidget);
    expect(find.text('Shows in your library with your other songs'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text(l10n.songFileGoesOn), findsOneWidget);
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      await files.dispose();
      await db.close();
    });
  });
}
