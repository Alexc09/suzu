import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/feature_actions.dart';
import 'package:music_player/app/wiring/player_wiring.dart' as wiring;
import 'package:music_player/app/wiring/playing_playlist.dart';
import 'package:music_player/core/navigation/list_place.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/mixes/mixes_view_model.dart';
import 'package:music_player/features/mixes/sound_mix_page.dart';

import '../core/ui_test_kit.dart';
import '../features/player_bar/player_test_kit.dart';

const _mixIndex = 3;

class _OneMix extends MixesViewModel {
  _OneMix(this.songIds);

  final List<int> songIds;

  @override
  Future<MixesState> build() async => MixesState(
    groupedSongCount: songIds.length,
    onHome: [
      MixView(
        mixIndex: _mixIndex,
        mood: MixMood.calm,
        names: const ['Made-up One', 'Made-up Two'],
        songIds: songIds,
        singingCount: 0,
        exampleSongs: const [],
        styleGuesses: const [],
        languageGuesses: const [],
        isOnHome: true,
      ),
    ],
    others: const [],
  );
}

/// A song started on a sound mix's own page ("See all" from Home) plays from that mix, so
/// "Playing from" opens it, also for a song far down the list (user, 2026-12-21: it worked only
/// from the few songs on the Home card).
void main() {
  setUpAll(loadAppFonts);

  late PlayerHarness h;

  Future<void> openMixPage(WidgetTester tester) async {
    usePhoneWindow(tester);
    await tester.runAsync(() async {
      h = await PlayerHarness.start(
        songCount: 30,
        overrides: [
          ...wiring.playerOverrides(),
          ...featureActionOverrides(),
          aiEnabledProvider.overrideWithValue(true),
        ],
      );
    });
    final songs = (await tester.runAsync(
      () => h.container.read(libraryRepositoryProvider).songsByIds(h.songIds),
    ))!;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: ProviderContainer(
          parent: h.container,
          overrides: [
            mixesViewModelProvider.overrideWith(() => _OneMix(h.songIds)),
            soundMixSongsProvider.overrideWith((ref, mixIndex) async => songs),
          ],
        ),
        child: themedApp(const SoundMixPage(mixIndex: _mixIndex), disableAnimations: true),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Closes the page inside the test, so its providers' closing timers run before the end checks.
  Future<void> closePage(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.runAsync(h.dispose);
  }

  Future<void> expectPlaysFromTheMix(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    expect(h.session.source, ListSource.mix);
    expect(h.session.listId, _mixIndex);
    expect(h.container.read(playingListPageProvider)?.place, const ListPlace(ListSource.mix, 3));
  }

  testWidgets('a song far down the mix page', (tester) async {
    await openMixPage(tester);
    final lastTitle = find.text('Made-up Song 30');
    await tester.scrollUntilVisible(lastTitle, 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(lastTitle);
    await tester.pump();
    await expectPlaysFromTheMix(tester);
    expect(h.player.state.currentSongId, h.songIds.last);
    await closePage(tester);
  });

  testWidgets('the mix page\'s Play button', (tester) async {
    await openMixPage(tester);
    await tester.tap(find.text('Play'));
    await tester.pump();
    await expectPlaysFromTheMix(tester);
    await closePage(tester);
  });
}
