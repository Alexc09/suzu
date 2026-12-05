import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/features/home/home_host.dart';
import 'package:music_player/features/home/home_page.dart';
import 'package:music_player/features/home/home_state.dart';
import 'package:music_player/features/home/home_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import 'home_test_kit.dart';

/// Shows a fixed state, or fails while [failuresLeft] is above 0. `play` stays the real one.
class _FixedHomeViewModel extends HomeViewModel {
  _FixedHomeViewModel(this._state, this._failures);

  final HomeState _state;
  final List<int> _failures;

  @override
  Future<HomeState> build() async {
    if (_failures.first > 0) {
      _failures.first--;
      throw StateError('made-up load failure');
    }
    return _state;
  }
}

/// The phone is analysing songs now (milestone 1 never does).
class _RunningAnalysis implements AnalysisRunningFlag {
  const _RunningAnalysis();

  @override
  bool get isRunning => true;

  @override
  Stream<bool> watchIsRunning() => Stream.value(true);
}

HomeSong _song(int id, String title) => HomeSong(
  id: id,
  mediaStoreId: 1000 + id,
  title: title,
  artist: 'Made-up Band',
);

final _recent = [
  _song(1, 'Paper Kites Fly'),
  _song(2, 'Lantern Road'),
  _song(3, 'Glass Harbour'),
];
final _favourites = [_song(4, 'Copper Sky'), _song(5, 'Quiet Engine')];
final _mostPlayed = [
  (song: _song(6, 'Moth Parade'), playCount: 23),
  (song: _song(7, 'Salt Window'), playCount: 1),
];
final _moreLike = HomeMoreLikeRow(
  seed: _song(1, 'Paper Kites Fly'),
  songs: [_song(8, 'Tin Garden'), _song(9, 'Fern Static')],
);
final _calmMix = HomeMixRow(
  mixIndex: 4,
  mood: MixMood.calm,
  names: const ['Harbour', 'Moonlit'],
  songCount: 31,
  songs: [_song(10, 'Harbour Lights'), _song(11, 'Moonlit Pier')],
);
final _energeticMix = HomeMixRow(
  mixIndex: 6,
  mood: MixMood.energetic,
  names: const ['Neon'],
  songCount: 1,
  songs: [_song(12, 'Neon Orchard')],
);

final _full = HomeState(
  hasMusicAccess: true,
  songCount: 40,
  analysedSongCount: 25,
  recentlyPlayed: _recent,
  favourites: _favourites,
  favouriteCount: 5,
  mostPlayed: _mostPlayed,
  hasHistory: true,
  moreLikeRow: _moreLike,
  mixRows: [_calmMix, _energeticMix],
  mixCount: 3,
  mixReason: HomeMixReason.recentListening,
);

final _fullWithoutMixes = HomeState(
  hasMusicAccess: true,
  songCount: 40,
  analysedSongCount: 25,
  recentlyPlayed: _recent,
  favourites: _favourites,
  favouriteCount: 5,
  mostPlayed: _mostPlayed,
  hasHistory: true,
  moreLikeRow: _moreLike,
);

const _noHistory = HomeState(
  hasMusicAccess: true,
  songCount: 40,
  analysedSongCount: 40,
  recentlyPlayed: [],
  favourites: [],
  favouriteCount: 0,
  mostPlayed: [],
  hasHistory: false,
);

const _noSongs = HomeState(
  hasMusicAccess: true,
  songCount: 0,
  analysedSongCount: 0,
  recentlyPlayed: [],
  favourites: [],
  favouriteCount: 0,
  mostPlayed: [],
  hasHistory: false,
);

const _moreLikeTitle = 'More like what you played';
const _calmTitle = 'Calm · Harbour, Moonlit & more';

void main() {
  late FakeHomeHost host;
  setUpAll(loadAppFonts);
  setUp(() => host = FakeHomeHost());

  Widget app(
    HomeState state, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
    bool isAiOn = true,
    bool isAnalysing = false,
    List<int>? failures,
  }) => ProviderScope(
    overrides: [
      homeViewModelProvider.overrideWith(
        () => _FixedHomeViewModel(state, failures ?? [0]),
      ),
      homeHostProvider.overrideWithValue(host),
      aiEnabledProvider.overrideWithValue(isAiOn),
      if (isAnalysing)
        analysisRunningFlagProvider.overrideWithValue(const _RunningAnalysis()),
      libraryServiceProvider.overrideWithValue(
        FakeLibraryService(isPermissionGranted: true),
      ),
    ],
    child: themedApp(
      const HomePage(),
      brightness: brightness,
      textScale: textScale,
    ),
  );

  Future<void> show(
    WidgetTester tester,
    HomeState state, {
    bool isAiOn = true,
    bool isAnalysing = false,
  }) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      app(state, isAiOn: isAiOn, isAnalysing: isAnalysing),
    );
    await tester.pumpAndSettle();
  }

  final pageScroll = find.byWidgetPredicate(
    (widget) =>
        widget is Scrollable && widget.axisDirection == AxisDirection.down,
  );

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 200, scrollable: pageScroll.first);
    await tester.pumpAndSettle();
  }

  for (final variant in themeVariants) {
    Future<void> showVariant(WidgetTester tester, HomeState state) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        app(
          state,
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('history, favourites and Row 1 in ${variant.name}', (
      tester,
    ) async {
      await showVariant(tester, _fullWithoutMixes);
      expect(find.text('Recently played'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
      await scrollTo(tester, find.text('23 plays'));
      expect(find.text('5 songs'), findsOneWidget);
      expect(find.text('1 play'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
      await scrollTo(tester, find.text(_moreLikeTitle));
      expect(find.text('Sounds close to Paper Kites Fly'), findsOneWidget);
      await scrollTo(tester, find.text('Fern Static'));
      await expectAccessibleTapTargets(tester);
    });

    testWidgets('sound mix rows in ${variant.name}', (tester) async {
      await showVariant(tester, _full);
      await scrollTo(tester, find.text('See all 3 mixes'));
      expect(find.text(_calmTitle), findsOneWidget);
      expect(find.text('Energetic · Neon & more'), findsOneWidget);
      expect(find.text('31 songs · picked by sound'), findsOneWidget);
      expect(find.text('1 song · picked by sound'), findsOneWidget);
      expect(find.text('Close to how your last songs sound.'), findsOneWidget);
    });

    testWidgets(
      'sound mix rows meet the tap-target guidelines in ${variant.name}',
      (tester) async {
        await showVariant(tester, _full);
        await scrollTo(tester, find.text('See all 3 mixes'));
        await expectAccessibleTapTargets(tester);
      },
    );

    testWidgets('no history in ${variant.name}', (tester) async {
      await showVariant(tester, _noHistory);
      expect(find.text('Songs you play show here.'), findsOneWidget);
      await scrollTo(
        tester,
        find.text('Your most-played songs show here once you start listening.'),
      );
      expect(
        find.text('Tap the heart on any song to keep it here.'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Your most-played songs appear here after a few days of listening.',
        ),
        findsNothing,
      );
      await expectAccessibleTapTargets(tester);
    });

    testWidgets('no songs in ${variant.name}', (tester) async {
      await showVariant(tester, _noSongs);
      expect(find.text('No music found on this phone'), findsOneWidget);
      expect(find.text('Recently played'), findsNothing);
      await expectAccessibleTapTargets(tester);
      await scrollTo(tester, find.text('Scan again'));
      await tester.tap(find.text('Scan again'));
      await scrollTo(tester, find.text('Choose music folder'));
      await tester.tap(find.text('Choose music folder'));
      expect(host.scanAgainCount, 1);
      expect(host.chooseFolderCount, 1);
    });

    testWidgets('music access lost banner in ${variant.name}', (tester) async {
      await showVariant(
        tester,
        const HomeState(
          hasMusicAccess: false,
          songCount: 40,
          analysedSongCount: 40,
          recentlyPlayed: [],
          favourites: [],
          favouriteCount: 0,
          mostPlayed: [],
          hasHistory: false,
        ),
      );
      expect(find.text('Music access was turned off'), findsOneWidget);
      await scrollTo(tester, find.text('Turn it back on'));
      await expectAccessibleTapTargets(tester);
    });

    testWidgets('load error with Try again in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      final failures = [1];
      await tester.pumpWidget(
        app(
          _noHistory,
          brightness: variant.brightness,
          textScale: variant.textScale,
          failures: failures,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text("Couldn't load Home"), findsOneWidget);
      await expectAccessibleTapTargets(tester);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text("Couldn't load Home"), findsNothing);
      expect(find.text('Songs you play show here.'), findsOneWidget);
    });
  }

  testWidgets('music access banner is not shown while access is on', (
    tester,
  ) async {
    await show(tester, _noHistory);
    expect(find.text('Music access was turned off'), findsNothing);
  });

  testWidgets('tapping a strip item plays its row from that song', (
    tester,
  ) async {
    await show(tester, _full);
    await scrollTo(tester, find.text('Quiet Engine'));
    await tester.tap(find.text('Quiet Engine'));
    expect(host.playCalls, hasLength(1));
    expect(host.playCalls.single.songIds, [4, 5]);
    expect(host.playCalls.single.startIndex, 1);
    expect(host.playCalls.single.listName, 'Favourites');
  });

  testWidgets('AI row ⋮ › Hide this row hides it; Undo brings it back', (
    tester,
  ) async {
    await show(tester, _full);
    await scrollTo(tester, find.text(_moreLikeTitle));
    await tester.tap(find.byTooltip('More for $_moreLikeTitle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hide this row'));
    await tester.pumpAndSettle();
    expect(find.text(_moreLikeTitle), findsNothing);
    expect(find.text('Tin Garden'), findsNothing);
    expect(find.text("'$_moreLikeTitle' hidden"), findsOneWidget);
    expect(find.text(_calmTitle), findsOneWidget); // only that row went

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text(_moreLikeTitle), findsOneWidget);
    expect(find.text('Tin Garden'), findsOneWidget);
  });

  testWidgets('the chevron collapses and expands an AI row', (tester) async {
    await show(tester, _full);
    await scrollTo(tester, find.text(_moreLikeTitle));
    expect(find.text('Tin Garden'), findsOneWidget);
    await tester.tap(find.byTooltip('Collapse $_moreLikeTitle'));
    await tester.pumpAndSettle();
    expect(find.text('Tin Garden'), findsNothing);
    expect(find.text(_moreLikeTitle), findsOneWidget);
    expect(find.text('Harbour Lights'), findsOneWidget); // other rows stay open

    await tester.tap(find.byTooltip('Expand $_moreLikeTitle'));
    await tester.pumpAndSettle();
    expect(find.text('Tin Garden'), findsOneWidget);
  });

  testWidgets(
    'while analysing, the chip shows progress until all songs are analysed; × hides it',
    (tester) async {
      await show(tester, _full, isAnalysing: true);
      const progress = '25 of 40 songs analysed';
      await scrollTo(tester, find.text(progress));
      await tester.tap(find.byTooltip('Hide progress'));
      await tester.pumpAndSettle();
      expect(find.text(progress), findsNothing);
      expect(find.text('Progress hidden.'), findsOneWidget);
    },
  );

  testWidgets('analysis chip is gone when every song is analysed', (
    tester,
  ) async {
    await show(tester, _noHistory, isAnalysing: true); // 40 of 40
    expect(find.textContaining('songs analysed'), findsNothing);
  });

  testWidgets('no analysis chip while nothing is being analysed', (
    tester,
  ) async {
    await show(tester, _full); // 25 of 40 have tags, but nothing runs.
    expect(find.textContaining('songs analysed'), findsNothing);
    expect(find.byTooltip('Hide progress'), findsNothing);
  });

  testWidgets('"See all 3 mixes" opens all mixes; a mix title opens its mix', (
    tester,
  ) async {
    await show(tester, _full);
    await scrollTo(tester, find.text('See all 3 mixes'));
    await tester.tap(find.text('See all 3 mixes'));
    expect(host.openAllMixesCount, 1);
    await scrollTo(tester, find.text(_calmTitle));
    await tester.tap(find.text(_calmTitle));
    expect(host.openedMixIndexes, [4]);
  });

  testWidgets('AI switch off hides the analysis chip and AI rows', (
    tester,
  ) async {
    await show(tester, _full, isAiOn: false, isAnalysing: true);
    await scrollTo(tester, find.text('Moth Parade'));
    await tester.drag(pageScroll.first, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.textContaining('songs analysed'), findsNothing);
    expect(find.text(_moreLikeTitle), findsNothing);
    expect(find.text(_calmTitle), findsNothing);
    expect(find.text('See all 3 mixes'), findsNothing);
  });
}
