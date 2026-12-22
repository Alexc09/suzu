import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/now_playing/more_like_this_sheet.dart';
import 'package:music_player/features/now_playing/now_playing_host.dart';
import 'package:music_player/features/now_playing/now_playing_page.dart';
import 'package:music_player/features/player_bar/player_controller.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import 'now_playing_test_kit.dart';

/// The app's own player controller behind Now playing; [busy] stands for a slow queue edit.
class _RealHost extends RecordingNowPlayingHost {
  _RealHost(this.ref, this.busy);
  final Ref ref;
  final Duration busy;
  @override
  Future<void> playAllNext(List<int> songIds) async {
    await super.playAllNext(songIds);
    if (busy > Duration.zero) await Future<void>.delayed(busy);
    await ref.read(playerControllerProvider.notifier).playAllNext(songIds);
  }
}

/// Taps in More like this: one at a time, and only the sheet closes.
void main() {
  late AppDatabase db;
  late List<int> ids;
  late FakePlayerService player;

  setUpAll(loadAppFonts);

  Future<void> settle(WidgetTester tester, [int rounds = 10]) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> open(WidgetTester tester, {required Duration busy}) async {
    usePhoneWindow(tester);
    await tester.runAsync(() async {
      (db, ids) = await nowPlayingDatabase(analysed: const [0, 1, 2, 3, 4, 5]);
    });
    player = idlePlayer();
    await player.setQueue([
      for (var i = 0; i < 3; i++) queueItem(ids[i], title: madeUpTitles[i]),
    ], playWhenReady: false);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(FixedClock(DateTime(2026, 3, 1, 15)).asClock),
          tuningProvider.overrideWithValue(
            const Tuning(moreLikeThis: MoreLikeThisTuning(randomness: 0)),
          ),
          playerServiceProvider.overrideWithValue(player),
          libraryServiceProvider.overrideWithValue(FakeLibraryService()),
          nowPlayingHostProvider.overrideWith((ref) => _RealHost(ref, busy)),
          aiEnabledProvider.overrideWithValue(true),
        ],
        child: themedApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute<void>(builder: (_) => const NowPlayingPage())),
              child: const Text('LIBRARY BELOW'),
            ),
          ),
          disableAnimations: true,
        ),
      ),
    );
    await tester.tap(find.text('LIBRARY BELOW'));
    await settle(tester);
    await tester.ensureVisible(find.text('More like this'));
    await tester.tap(find.text('More like this'));
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(db.close);
    player.dispose();
    await tester.pump(const Duration(seconds: 5));
  }

  String now() => madeUpTitles[ids.indexOf(player.state.currentSongId!)];

  bool isSheetOpen() => find.byType(MoreLikeThisSheet).evaluate().isNotEmpty;
  bool isNowPlayingOpen() => find.byType(NowPlayingPage).evaluate().isNotEmpty;

  testWidgets('a tap on a song plays it and closes the sheet', (tester) async {
    await open(tester, busy: Duration.zero);
    await tester.tap(find.text('Night Market'));
    await settle(tester);
    expect(now(), 'Night Market');
    expect(isSheetOpen(), isFalse);
    expect(isNowPlayingOpen(), isTrue);
    await close(tester);
  });

  for (final (label, isSong) in [('Night Market', true), ('Play these next', false)]) {
    testWidgets('two taps on "$label" while the queue changes count once', (tester) async {
      await open(tester, busy: const Duration(milliseconds: 300));
      final songBefore = now();
      final place = tester.getCenter(find.text(label));
      await tester.tapAt(place);
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tapAt(place);
      await settle(tester, 20);
      expect(now(), isSong ? label : songBefore);
      expect(isSheetOpen(), isFalse);
      expect(isNowPlayingOpen(), isTrue);
      await close(tester);
    });
  }

  testWidgets('a tap on the song that began to play meanwhile goes on with it', (tester) async {
    await open(tester, busy: Duration.zero);
    // The first song ends; the queue goes on with the second, which the sheet lists too.
    await player.skipToNext();
    await settle(tester);
    final playing = now();
    await tester.tap(
      find.descendant(of: find.byType(MoreLikeThisSheet), matching: find.text(playing)).last,
    );
    await settle(tester);
    expect(now(), playing);
    expect(isSheetOpen(), isFalse);
    expect(isNowPlayingOpen(), isTrue);
    await close(tester);
  });
}
