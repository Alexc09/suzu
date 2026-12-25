import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/core/shuffle/shuffle_sheet.dart';
import 'package:music_player/core/shuffle/similarity_check.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/mini_player.dart';
import 'package:music_player/data/chords/chords_repository.dart';
import 'package:music_player/data/chords/chords_settings.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/features/home/home_page.dart';
import 'package:music_player/features/now_playing/chords/chord_model_sheet.dart';
import 'package:music_player/features/now_playing/chords/chord_progression_line.dart';
import 'package:music_player/features/now_playing/chords/chord_progression_sheet.dart';
import 'package:music_player/features/now_playing/now_playing_page.dart';
import 'package:music_player/features/settings/app_settings_view_model.dart';
import 'package:music_player/features/sound/autoeq_sheet.dart';
import 'package:music_player/features/sound/copy_settings_sheet.dart';
import 'package:music_player/features/sound/effects/effects_sheet.dart';
import 'package:music_player/features/sound/effects/own_sounds_view.dart';
import 'package:music_player/features/sound/sound_page.dart';
import 'package:music_player/features/sound/sound_view_model.dart';
import 'package:music_player/platform/models.dart' show ChordModel;
import 'package:music_player/platform/song_lyrics_service.dart';

import '../../core/ui_test_kit.dart';
import '../../features/now_playing/chords_test_kit.dart' show madeUpChords;
import '../../features/now_playing/lyrics_test_kit.dart' show madeUpLrc;
import '../app_test_kit.dart';
import 'layout_faults.dart';
import 'layout_test_kit.dart';

/// The rarer states and sheets of the player hold their words in every language, at normal and at
/// large text.
void main() {
  setUpAll(loadAppFonts);

  testWidgets('Analysing chords', (tester) async {
    late int songId;
    final app = await _open(
      tester,
      seedMore: (db, ids) async {
        songId = ids.first;
        await (db.delete(db.songChordResults)..where((row) => row.songId.equals(songId))).go();
      },
    );
    await _toggle(tester, 'Chords');
    app.chords.sendProgress(songId, 0.42);
    await settleLayout(tester);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await expectLayoutHolds(tester, 'Analysing chords');
  });

  testWidgets('Detailed chords on their way, with the sheet to choose them', (tester) async {
    final app = await _open(tester);
    await _toggle(tester, 'Chords');
    final faults = await layoutFaultsOf(tester, 'Get detailed chords');
    final songId = app.player.state.currentSongId!;
    // The check ends in Japanese and at large text.
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.runAsync(
      () => containerOf(tester).read(appSettingsProvider.notifier).setAppLanguage('en'),
    );
    await settleLayout(tester);
    await tapLayout(tester, find.text('Get detailed ones'));
    app.chords.sendProgress(songId, 0.42, model: ChordModel.detailed);
    await settleLayout(tester);
    expect(find.text('Stop'), findsOneWidget);
    faults.addAll(await layoutFaultsOf(tester, 'Detailed on their way'));
    final page = find.byType(NowPlayingPage);
    unawaited(
      showChordModelSheet(tester.element(page), tester.state<ConsumerState>(page).ref, songId),
    );
    await settleLayout(tester);
    faults.addAll(await layoutFaultsOf(tester, 'Chords of this song'));
    expectNoLayoutFaults(faults);
  });

  testWidgets('Progression in another key', (tester) async {
    final app = await _open(
      tester,
      seedMore: (db, ids) => ChordsRepository(db, DateTime.now).save(
        ids.first,
        madeUpChords([
          for (var round = 0; round < 12; round++)
            for (final (root, quality) in [(3, 'm'), (8, ''), (1, ''), (10, 'm')])
              (root, quality, 4),
        ], keyPitchClass: 8),
        songDurationMs: 200000,
      ),
    );
    await _toggle(tester, 'Chords');
    expect(find.byType(ChordProgressionLine), findsOneWidget);
    final faults = await layoutFaultsOf(tester, 'Progression line');
    unawaited(showChordProgressionSheet(_nowPlaying(tester), app.player.state.currentSongId!));
    await settleLayout(tester);
    faults.addAll(await layoutFaultsOf(tester, 'Progression other key'));
    expectNoLayoutFaults(faults);
  });

  testWidgets('Shuffle sheet', (tester) async {
    await pumpLayoutApp(tester);
    final faults = <String>{};
    for (final (name, isAiOn, analysed) in [
      ('Shuffle sheet', true, 5),
      ('Shuffle sheet AI off', false, 5),
      ('Shuffle sheet nothing analysed', true, 0),
    ]) {
      unawaited(
        showShuffleSheet(
          _home(tester),
          ShuffleSheetOptions(
            place: ShuffleSheetPlace.playing,
            listName: 'Made-up list',
            songCount: 14,
            currentKind: ShuffleKind.random,
            similarity: SimilarityCheck(
              isAiOn: isAiOn,
              libraryAnalysedCount: analysed,
              analysedCount: analysed,
              songCount: 14,
            ),
          ),
        ),
      );
      await settleLayout(tester);
      faults.addAll(await layoutFaultsOf(tester, name));
      Navigator.of(tester.element(find.byType(ShuffleSheet))).pop();
      await settleLayout(tester);
    }
    expectNoLayoutFaults(faults);
  });

  testWidgets('Advanced equalizer with a picked point', (tester) async {
    await _openEqualizer(tester);
    containerOf(tester).read(soundViewModelProvider.notifier).selectPoint(0);
    await settleLayout(tester);
    await expectLayoutHolds(tester, 'Picked point');
  });

  testWidgets('Find your headphones and Copy settings', (tester) async {
    await _openEqualizer(tester);
    final page = tester.element(find.byType(SoundPage));
    unawaited(showAutoEqSheet(page, outputName: 'Made-up headphones', appliedId: null));
    await settleLayout(tester);
    final faults = await layoutFaultsOf(tester, 'AutoEq');
    await tester.enterText(find.byType(TextField), 'zzzzzz');
    await settleLayout(tester);
    faults.addAll(await layoutFaultsOf(tester, 'AutoEq nothing found'));
    Navigator.of(tester.element(find.byType(AutoEqSheet))).pop();
    await settleLayout(tester);
    final sound = containerOf(tester).read(soundViewModelProvider).sound!;
    unawaited(
      showCopySettingsSheet(
        page,
        sound: sound,
        target: sound.outputs.first,
        targets: containerOf(tester).read(tuningProvider).sound.loudnessTargetsLufs,
      ),
    );
    await settleLayout(tester);
    faults.addAll(await layoutFaultsOf(tester, 'Copy settings'));
    expectNoLayoutFaults(faults);
  });

  testWidgets('Mini player on other screens', (tester) async {
    await pumpLayoutApp(tester);
    final container = containerOf(tester);
    await container.read(speedPitchProvider.notifier).setSpeed(1.25);
    await container.read(speedPitchProvider.notifier).setPitch(-5);
    final faults = <String>{};
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final size in const [Size(320, 640), Size(780, 360), Size(800, 1200)]) {
      tester.view.physicalSize = size * tester.view.devicePixelRatio;
      for (final textScale in layoutTextScales) {
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        for (final language in layoutLanguages) {
          await tester.runAsync(
            () => container.read(appSettingsProvider.notifier).setAppLanguage(language),
          );
          await settleLayout(tester);
          expect(find.byType(MiniPlayer), findsOneWidget);
          final name = 'Mini ${size.width.round()} $language ${(textScale * 100).round()}%';
          await takeLayoutPicture(tester, name);
          faults.addAll([
            for (final fault in layoutFaults(tester))
              if (fault.contains('mini_player') || fault.contains('speed_badge')) '$name $fault',
          ]);
        }
      }
    }
    while (tester.takeException() != null) {}
    expectNoLayoutFaults(faults);
  });

  testWidgets('Chords: Overview with big letters', (tester) async {
    await _open(tester);
    containerOf(tester)
        .read(chordsSettingsProvider.notifier)
        .change((_) => const ChordsSettings(isOverview: true, overview: ChordOverview.bigLetters));
    await _toggle(tester, 'Chords');
    await expectLayoutHolds(tester, 'Big letters');
  });

  testWidgets('Lyrics with chords', (tester) async {
    await _open(tester, lrc: madeUpLrc);
    containerOf(
      tester,
    ).read(chordsSettingsProvider.notifier).change((_) => const ChordsSettings(isWithLyrics: true));
    await _toggle(tester, 'Lyrics');
    await expectLayoutHolds(tester, 'Lyrics with chords');
  });

  testWidgets('Add your own sound', (tester) async {
    await pumpLayoutApp(tester);
    unawaited(showEffectsSheet(_home(tester)));
    await settleLayout(tester);
    containerOf(tester).read(ownSoundsViewProvider.notifier).startAdding();
    await settleLayout(tester);
    await expectLayoutHolds(tester, 'Add your own sound');
  });

  testWidgets('Badges for speed and effects', (tester) async {
    await _open(tester);
    final container = containerOf(tester);
    await container.read(speedPitchProvider.notifier).setSpeed(1.25);
    await container.read(speedPitchProvider.notifier).setPitch(-5);
    container.read(effectsProvider.notifier).setAmount(SoundEffect.reverb, 30);
    await settleLayout(tester);
    await expectLayoutHolds(tester, 'Badges');
  });

  testWidgets('Menu of Now playing', (tester) async {
    await _open(tester);
    await expectLayoutHolds(
      tester,
      'Now playing menu',
      before: () async {
        if (find.byIcon(AppIcons.bedtime).evaluate().isNotEmpty) {
          Navigator.of(_nowPlaying(tester)).pop();
          await settleLayout(tester);
        }
        await tapLayout(
          tester,
          find.descendant(
            of: find.byType(NowPlayingPage),
            matching: find.byIcon(AppIcons.moreVert),
          ),
        );
      },
    );
  });
}

/// Now playing over the app, at a chord of the first song, which has [lrc] as its lyrics.
Future<TestApp> _open(
  WidgetTester tester, {
  String? lrc,
  Future<void> Function(AppDatabase db, List<int> songIds)? seedMore,
}) async {
  final app = await pumpLayoutApp(tester, seedMore: seedMore);
  if (lrc != null) {
    for (var id = 1; id <= 14; id++) {
      app.lyrics.lyricsByMediaStoreId[id] = SongLyricsFiles(lrcFileText: lrc);
    }
  }
  await app.player.seekTo(6000);
  await tapLayout(tester, find.byType(MiniPlayer));
  return app;
}

Future<void> _openEqualizer(WidgetTester tester) async {
  await pumpLayoutApp(tester);
  unawaited(Navigator.of(_home(tester)).push(SoundPage.route()));
  await settleLayout(tester);
  containerOf(tester).read(soundViewModelProvider.notifier).setView(SoundView.advanced);
  await settleLayout(tester);
}

Future<void> _toggle(WidgetTester tester, String action) =>
    tapLayout(tester, find.widgetWithText(InkWell, action).last);

BuildContext _home(WidgetTester tester) => tester.element(find.byType(HomePage));

BuildContext _nowPlaying(WidgetTester tester) => tester.element(find.byType(NowPlayingPage));
