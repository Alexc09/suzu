import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/lyrics/lyrics_config.dart';
import 'package:music_player/data/lyrics/lyrics_models.dart';
import 'package:music_player/data/lyrics/lyrics_providers.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/now_playing/lyrics/lyric_line_view.dart';
import 'package:music_player/features/now_playing/lyrics/synced_lyrics_view.dart';
import 'package:music_player/features/now_playing/now_playing_view_model.dart';
import 'package:music_player/platform/models/player_state.dart';

import '../../core/ui_test_kit.dart';

const int _lineMs = 4000;
const int _lineCount = 40;

/// Synced lyrics with many lines, each four seconds long (all made up).
void main() {
  setUpAll(loadAppFonts);

  late StreamController<PlayerState> states;

  Future<void> show(WidgetTester tester, {List<LyricLine>? lines}) async {
    usePhoneWindow(tester);
    states = StreamController.broadcast();
    addTearDown(states.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore({})),
          lyricsConfigProvider.overrideWith((ref) async => const LyricsConfig()),
          nowPlayingPlayerStateProvider.overrideWith((ref) => states.stream),
        ],
        child: themedApp(
          SyncedLyricsView(
            lyrics: SyncedLyrics(
              source: LyricsSource.values.first,
              lines:
                  lines ??
                  [
                    for (var i = 0; i < _lineCount; i++)
                      LyricLine(
                        startMs: i * _lineMs,
                        endMs: (i + 1) * _lineMs,
                        text: 'Made-up line $i',
                      ),
                  ],
            ),
            showsTranslation: false,
            isKaraokeOn: true,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> goTo(WidgetTester tester, int positionMs, {int durationMs = 200000}) async {
    states.add(PlayerState.empty.copyWith(positionMs: positionMs, durationMs: durationMs));
    await tester.pump();
    await tester.pumpAndSettle();
  }

  List<LyricLinePlace> places(WidgetTester tester) => [
    for (final line in tester.widgetList<LyricLineView>(
      find.byType(LyricLineView, skipOffstage: false),
    ))
      line.place,
  ];

  testWidgets('the next line builds only the lines that change', (tester) async {
    await show(tester);
    await goTo(tester, 10 * _lineMs + 100);
    final built = <String>[];
    debugOnRebuildDirtyWidget = (element, _) {
      if (element.widget case LyricLineView(:final line)) built.add(line.text);
    };
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    await goTo(tester, 11 * _lineMs + 100);
    debugOnRebuildDirtyWidget = null;
    expect(built, unorderedEquals(['Made-up line 10', 'Made-up line 11']));
  });

  testWidgets('every line knows its place, also after a jump forward and back', (tester) async {
    await show(tester);
    for (final current in [0, 1, 30, 5, 4, 39]) {
      await goTo(tester, current * _lineMs + 100);
      expect(places(tester), [
        for (var i = 0; i < _lineCount; i++)
          i < current
              ? LyricLinePlace.past
              : i == current
              ? LyricLinePlace.current
              : LyricLinePlace.upcoming,
      ], reason: 'at line $current');
    }
  });

  testWidgets('the current line is kept at 42% of the height, also after a far jump', (
    tester,
  ) async {
    await show(tester);
    final view = tester.getRect(find.byType(SyncedLyricsView));
    for (final current in [3, 4, 35, 1]) {
      await goTo(tester, current * _lineMs + 100);
      final line = tester.getRect(find.byType(LyricLineView).at(current));
      expect((line.center.dy - view.top) / view.height, closeTo(0.42, 0.002), reason: '$current');
    }
  });

  testWidgets('a last gap without an end uses the song length known when it begins', (
    tester,
  ) async {
    await show(
      tester,
      lines: const [
        LyricLine(startMs: 0, endMs: 4000, text: 'Made-up line'),
        LyricLine(startMs: 4000, text: ''),
      ],
    );
    await goTo(tester, 100, durationMs: 60000);
    states.add(PlayerState.empty.copyWith(positionMs: 5000, durationMs: 90000));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.widgetList<LyricLineView>(find.byType(LyricLineView)).last.songDurationMs, 90000);
  });
}
