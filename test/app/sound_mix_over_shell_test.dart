import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/shell/app_shell.dart';
import 'package:music_player/app/wiring/feature_actions.dart';
import 'package:music_player/app/wiring/player_wiring.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/home/home_host.dart';
import 'package:music_player/features/mixes/mixes_view_model.dart';
import 'package:music_player/features/mixes/sound_mix_page.dart';
import 'package:music_player/features/search/search_actions.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../core/ui_test_kit.dart';
import '../data/test_kit.dart';

const _miniPlayerKey = ValueKey('mini player');

const _mix = MixView(
  mixIndex: 0,
  mood: MixMood.calm,
  names: ['Moon Pool', 'Quiet Harbour'],
  songIds: [],
  singingCount: 0,
  exampleSongs: [],
  styleGuesses: [],
  languageGuesses: [],
  isOnHome: true,
);

class _OneMix extends MixesViewModel {
  @override
  Future<MixesState> build() async =>
      const MixesState(groupedSongCount: 2, onHome: [_mix], others: []);
}

/// A mix opens inside the tab, so the mini player and the bottom bar stay, from each place that
/// opens one.
void main() {
  setUpAll(loadAppFonts);

  final openers = <String, void Function(BuildContext, WidgetRef)>{
    'Home': (context, ref) => ref.read(homeHostProvider).openSoundMix(context, 0),
    'All sound mixes': (context, ref) => ref.read(homeHostProvider).openAllSoundMixes(context),
    'Search': (context, ref) => ref.read(searchActionsProvider).onOpenSoundMix!(context, '0'),
  };
  for (final MapEntry(key: place, value: open) in openers.entries) {
    testWidgets('a mix opened from $place keeps the mini player and the bottom bar', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final db = inMemoryDatabase();
      final player = FakePlayerService();
      addTearDown(player.dispose);
      var miniPlayerTaps = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...playerOverrides(),
            ...featureActionOverrides(),
            databaseProvider.overrideWithValue(db),
            playerServiceProvider.overrideWithValue(player),
            libraryServiceProvider.overrideWithValue(FakeLibraryService()),
            mixesViewModelProvider.overrideWith(_OneMix.new),
            soundMixSongsProvider.overrideWith((ref, mixIndex) async => const []),
          ],
          child: MaterialApp(
            theme: buildAppTheme(AppThemeChoice.system, Brightness.light),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: AppShell(
              miniPlayer: GestureDetector(
                key: _miniPlayerKey,
                behavior: HitTestBehavior.opaque,
                onTap: () => miniPlayerTaps++,
                child: const SizedBox(width: double.infinity, height: 64),
              ),
              tabRouteBuilder: (settings, {required tab, required rootScrollController}) =>
                  MaterialPageRoute<void>(
                    settings: settings,
                    builder: (_) => Scaffold(
                      body: Center(
                        child: Consumer(
                          builder: (context, ref, _) => TextButton(
                            onPressed: () => open(context, ref),
                            child: const Text('open a mix'),
                          ),
                        ),
                      ),
                    ),
                  ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('open a mix').hitTestable());
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      if (place == 'All sound mixes') {
        await tester.tap(find.textContaining('Moon Pool').first);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.byType(SoundMixPage), findsOneWidget);
      await tester.tap(find.byKey(_miniPlayerKey));
      expect(miniPlayerTaps, 1);
      for (final tab in ['Home', 'Library', 'Playlists']) {
        expect(find.text(tab).hitTestable(), findsWidgets);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(db.close);
      await tester.pump(const Duration(seconds: 1));
    });
  }
}
