import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:music_player/core/navigation/shell_routes.dart';
import 'package:music_player/core/widgets/app_bottom_nav.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/data/chords/own_progression.dart';
import 'package:music_player/data/chords/own_progressions_repository.dart';
import 'package:music_player/features/mixes/all_sound_mixes_page.dart';
import 'package:music_player/features/mixes/sound_mix_page.dart';
import 'package:music_player/shared/progressions/open_progressions.dart';

import '../../core/ui_test_kit.dart';
import 'layout_test_kit.dart';

/// Chord progressions, Stats, the mixes and the main pages without songs hold their words in every
/// language, at normal and at large text.
void main() {
  setUpAll(loadAppFonts);

  const steps = [OwnStep(1, isMinor: false), OwnStep(5, isMinor: false), OwnStep(6, isMinor: true)];

  testWidgets('Chord progressions', (tester) async {
    await pumpLayoutApp(
      tester,
      seedMore: (db, _) => OwnProgressionsRepository(db, DateTime.now).add('Made-up loop', steps),
    );
    await openLayout(tester, openChordProgressions);
    await expectLayoutHolds(tester, 'Chord progressions');
  });

  testWidgets('New progression', (tester) async {
    await pumpLayoutApp(tester);
    await openLayout(tester, openOwnProgressionEditor);
    await expectLayoutHolds(tester, 'New progression');
  });

  testWidgets('an own progression, a picked step and the discard question', (tester) async {
    await pumpLayoutApp(tester);
    await openLayout(
      tester,
      (context) => openOwnProgressionEditor(
        context,
        edited: OwnProgression(
          id: 'own-1',
          name: 'Made-up loop',
          steps: steps,
          createdAt: DateTime(2026),
        ),
      ),
    );
    final faults = await layoutFaultsOf(tester, 'Own progression');
    await tapLayout(tester, find.text('4').first);
    faults.addAll(await layoutFaultsOf(tester, 'Picked step'));
    await tester.binding.handlePopRoute();
    await settleLayout(tester);
    expect(find.byType(BottomSheetFrame), findsOne);
    faults.addAll(await layoutFaultsOf(tester, 'Discard progression'));
    expectNoLayoutFaults(faults);
  });

  testWidgets('Stats', (tester) async {
    await pumpLayoutApp(tester);
    await openLayout(tester, (context) => Navigator.of(context).pushNamed(ShellRoutes.stats));
    await expectLayoutHolds(tester, 'Stats');
  });

  testWidgets('a mix', (tester) async {
    await pumpLayoutApp(tester);
    await openLayout(tester, (context) => Navigator.of(context).push(soundMixRoute(0)));
    await expectLayoutHolds(tester, 'A mix');
  });

  testWidgets('all mixes', (tester) async {
    await pumpLayoutApp(tester);
    await openLayout(
      tester,
      (context) => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const AllSoundMixesPage())),
    );
    await expectLayoutHolds(tester, 'All mixes');
  });

  for (final name in ['Home', 'Library', 'Playlists', 'Stats']) {
    testWidgets('$name without songs', (tester) async {
      await pumpEmptyLayoutApp(tester);
      name == 'Stats'
          ? await openLayout(
              tester,
              (context) => Navigator.of(context).pushNamed(ShellRoutes.stats),
            )
          : await tapLayout(
              tester,
              find.descendant(of: find.byType(AppBottomNav), matching: find.text(name)),
            );
      await expectLayoutHolds(tester, 'Empty $name');
    });
  }
}
