import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/mini_player.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/chords/chord_shapes.dart';
import 'package:music_player/data/chords/chords_settings.dart';
import 'package:music_player/features/now_playing/chords/chord_progression_sheet.dart';
import 'package:music_player/features/now_playing/chords/chords_view_sheet.dart';
import 'package:music_player/features/now_playing/more_like_this_sheet.dart';
import 'package:music_player/features/now_playing/now_playing_page.dart';
import 'package:music_player/features/now_playing/sleep_timer/sleep_timer_sheet.dart';
import 'package:music_player/features/now_playing/song_info_sheet.dart';
import 'package:music_player/features/now_playing/speed_pitch_sheet.dart';
import 'package:music_player/features/settings/app_settings_view_model.dart';
import 'package:music_player/platform/song_lyrics_service.dart';

import '../../core/ui_test_kit.dart';
import '../../features/now_playing/lyrics_test_kit.dart';
import '../app_test_kit.dart';
import 'layout_faults.dart';
import 'layout_test_kit.dart';

/// Now playing with its views and sheets holds its words in every language, at normal and at large
/// text.
void main() {
  setUpAll(loadAppFonts);

  testWidgets('Now playing', (tester) async {
    await _open(tester);
    await expectLayoutHolds(tester, 'Now playing');
  });

  testWidgets('Now playing on a small phone, upright and sideways', (tester) async {
    await _open(tester);
    final faults = <String>{};
    for (final size in const [Size(360, 640), Size(780, 360)]) {
      faults.addAll(await _faultsAt(tester, size, 'Now playing'));
      await _toggle(tester, 'Lyrics');
      faults.addAll(await _faultsAt(tester, size, 'No lyrics'));
      await _toggle(tester, 'Chords');
      faults.addAll(await _faultsAt(tester, size, 'Chords'));
      // Sideways, the last size, the chords have no quick actions.
      if (size.height > size.width) await _toggle(tester, 'Chords');
    }
    expect(faults, isEmpty, reason: faults.join('\n'));
  });

  testWidgets('Now playing with lyrics', (tester) async {
    await _open(tester, lrc: madeUpLrc);
    await _toggle(tester, 'Lyrics');
    await expectLayoutHolds(tester, 'Lyrics');
  });

  testWidgets('Now playing without lyrics', (tester) async {
    await _open(tester);
    await _toggle(tester, 'Lyrics');
    await expectLayoutHolds(tester, 'No lyrics');
  });

  for (final (name, settings) in [
    ('Big chord', const ChordsSettings()),
    ('Chord cards', const ChordsSettings(style: ChordStyle.cards)),
    ('Chord table', const ChordsSettings(style: ChordStyle.table, guitarCapo: 2)),
    ('Piano', const ChordsSettings(instrument: ChordInstrument.piano)),
    ('Overview', const ChordsSettings(isOverview: true)),
  ]) {
    testWidgets('Chords: $name', (tester) async {
      await _open(tester);
      containerOf(tester).read(chordsSettingsProvider.notifier).change((_) => settings);
      await _toggle(tester, 'Chords');
      await expectLayoutHolds(tester, 'Chords $name');
    });
  }

  for (final (name, show) in <(String, void Function(BuildContext context, int songId))>[
    ('Song info', (context, songId) => unawaited(showSongInfoSheet(context, songId))),
    ('Progression', (context, songId) => unawaited(showChordProgressionSheet(context, songId))),
    ('Chords view sheet', (context, _) => unawaited(showChordsViewSheet(context))),
    ('More like this', (context, songId) => unawaited(showMoreLikeThisSheet(context, songId))),
    ('Speed and pitch', (context, _) => unawaited(showSpeedPitchSheet(context))),
    ('Sleep timer', (context, _) => unawaited(showSleepTimerSheet(context))),
  ]) {
    testWidgets(name, (tester) async {
      final app = await _open(tester);
      final page = tester.element(find.byType(NowPlayingPage));
      show(page, app.player.state.currentSongId!);
      await settleLayout(tester);
      await expectLayoutHolds(tester, name);
    });
  }
}

/// Now playing over the app, at a chord of the first song, which has [lrc] as its lyrics.
Future<TestApp> _open(WidgetTester tester, {String? lrc}) async {
  final app = await pumpLayoutApp(tester);
  if (lrc != null) {
    for (var id = 1; id <= 14; id++) {
      app.lyrics.lyricsByMediaStoreId[id] = SongLyricsFiles(lrcFileText: lrc);
    }
  }
  await app.player.seekTo(6000);
  await tapLayout(tester, find.byType(MiniPlayer));
  return app;
}

Future<void> _toggle(WidgetTester tester, String action) =>
    tapLayout(tester, find.widgetWithText(InkWell, action).last);

/// The faults at normal text on a screen of [size], also a play button or quick actions that are not on
/// the screen without scrolling.
Future<Set<String>> _faultsAt(WidgetTester tester, Size size, String view) async {
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  final settings = containerOf(tester).read(appSettingsProvider.notifier);
  final faults = <String>{};
  for (final language in layoutLanguages) {
    await tester.runAsync(() => settings.setAppLanguage(language));
    await settleLayout(tester);
    final name = '$view ${size.width.round()} $language 100%';
    await takeLayoutPicture(tester, name);
    faults.addAll([for (final fault in layoutFaults(tester)) '$name $fault']);
    final hasQuickActions = view != 'Chords' || size.height > size.width;
    if (view == 'No lyrics' && size.width > size.height) {
      final pane = tester.getRect(
        find
            .ancestor(
              of: find.byIcon(AppIcons.travelExplore),
              matching: find.byType(SingleChildScrollView),
            )
            .first,
      );
      final pill = tester.getRect(
        find.ancestor(of: find.byIcon(AppIcons.travelExplore), matching: find.byType(PillButton)),
      );
      if (pill.bottom > pane.bottom + 0.5) {
        faults.add('$name below the pane: the online button (?)');
      }
    }
    for (final button in [AppIcons.pause, if (hasQuickActions) AppIcons.queueMusic]) {
      if (find.byIcon(button).hitTestable().evaluate().isEmpty) {
        faults.add('$name out of reach: "$button" (?)');
      }
    }
  }
  await tester.runAsync(() => settings.setAppLanguage('en'));
  await settleLayout(tester);
  return faults;
}
