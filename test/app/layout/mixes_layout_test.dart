import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/app_menu.dart';
import 'package:music_player/core/widgets/mix_card.dart' show MixCard;
import 'package:music_player/core/widgets/song_row.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/hidden_mixes_store.dart';
import 'package:music_player/features/mixes/all_sound_mixes_page.dart';
import 'package:music_player/features/mixes/mixes_view_model.dart';
import 'package:music_player/features/mixes/sound_mix_page.dart';

import '../../core/ui_test_kit.dart';
import 'layout_test_kit.dart';

/// The mixes with songs hold their words in every language, at normal and at large text.
const Timeout _timeout = Timeout(Duration(seconds: 60));

void main() {
  setUpAll(loadAppFonts);

  /// Enough songs in each mix, and enough of them of one style for a guess.
  const fewMixes = Tuning(mixes: MixTuning(mixCount: 4, homeMixCount: 2, guessMinSongs: 2));

  /// The mixes are made on another thread, which takes longer than the database.
  Future<MixesState> waitForMixes(
    WidgetTester tester, [
    bool Function(MixesState mixes)? isReady,
  ]) async {
    for (var i = 0; i < 40; i++) {
      final mixes = containerOf(tester).read(mixesViewModelProvider).value;
      if (mixes != null && (isReady?.call(mixes) ?? true)) return mixes;
      await settleLayout(tester);
    }
    fail('The mixes do not load: ${containerOf(tester).read(mixesViewModelProvider)}');
  }

  Future<void> openAllMixes(WidgetTester tester) => openLayout(
    tester,
    (context) => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const AllSoundMixesPage())),
  );

  testWidgets('all mixes, one of them hidden from Home', timeout: _timeout, (tester) async {
    await pumpLayoutApp(tester, tuning: fewMixes);
    await openAllMixes(tester);
    final mixes = await waitForMixes(tester);
    expect(mixes.onHome, isNotEmpty);
    expect(mixes.others, isNotEmpty);
    final container = containerOf(tester);
    // Not awaited: it waits for a provider, which answers only while frames are pumped. Started in
    // `runAsync`, or the settings it saves block the next change of language for good.
    await tester.runAsync(() async {
      unawaited(() async {
        final all = await container.read(soundRepositoryProvider).soundMixes();
        await container
            .read(hiddenMixesProvider.notifier)
            .hide(all.firstWhere((mix) => mix.mixIndex == mixes.onHome.first.mixIndex));
      }());
    });
    await waitForMixes(tester, (mixes) => mixes.hidden.isNotEmpty);
    expect(find.byType(MixCard), findsWidgets);
    await expectLayoutHolds(tester, 'All mixes');
  });

  testWidgets('a mix and the menu of its song', timeout: _timeout, (tester) async {
    await pumpLayoutApp(tester, tuning: fewMixes);
    await openAllMixes(tester);
    final mix = (await waitForMixes(tester)).onHome.first;
    // Home is off stage now, so the page in front opens the next one.
    unawaited(
      Navigator.of(
        tester.element(find.byType(AllSoundMixesPage)),
      ).push(soundMixRoute(mix.mixIndex)),
    );
    await settleLayout(tester);
    expect(find.byType(SongRow), findsWidgets);
    final faults = await layoutFaultsOf(tester, 'A mix');
    faults.addAll(
      await menuFaultsOf(tester, 'Menu of a song in a mix', () async {
        // At large text the first song starts below the screen.
        await tester.ensureVisible(find.byType(SongRow).first);
        await tester.pump();
        tester.widget<SongRow>(find.byType(SongRow).first).onMore!();
        await settleLayout(tester);
        expect(find.byType(AppMenuChoice), findsWidgets);
      }),
    );
    expectNoLayoutFaults(faults);
  });
}
