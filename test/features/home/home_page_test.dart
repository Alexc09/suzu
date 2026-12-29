import 'dart:async';
import 'dart:io' show FileSystemException;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/widgets/section_header.dart';
import 'package:music_player/data/chords/library_progressions.dart';
import 'package:music_player/data/chords/library_progressions_repository.dart';
import 'package:music_player/data/chords/own_progressions_repository.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/features/home/home_host.dart';
import 'package:music_player/features/home/home_carousel.dart';
import 'package:music_player/features/home/home_library_links.dart';
import 'package:music_player/features/home/home_library_tiles.dart';
import 'package:music_player/features/home/home_page.dart';
import 'package:music_player/features/home/home_state.dart';
import 'package:music_player/features/home/home_view_model.dart';
import 'package:music_player/features/music_map/home_card/music_map_home_card.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/shared/progressions/chord_progressions_page.dart';
import 'package:music_player/shared/song_lists/no_music.dart';

import '../../core/ui_test_kit.dart';
import '../../data/chords/library_progressions_kit.dart';
import '../../shared/progressions/progressions_page_kit.dart' show savePicture;
import '../analysis_fakes.dart';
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

  int? hiddenMix;
  bool isPhoneFull = false;

  @override
  Future<Future<void> Function()> hideMix(int mixIndex) async {
    if (isPhoneFull) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      throw const FileSystemException('writeFrom failed', 'settings.json');
    }
    hiddenMix = mixIndex;
    return () async => hiddenMix = null;
  }
}

HomeSong _song(int id, String title) =>
    HomeSong(id: id, mediaStoreId: 1000 + id, title: title, artist: 'Made-up Band');

final _recent = [_song(1, 'Paper Kites Fly'), _song(2, 'Lantern Road'), _song(3, 'Glass Harbour')];
final _favourites = [_song(4, 'Copper Sky'), _song(5, 'Quiet Engine')];
final _mostPlayed = [
  (song: _song(6, 'Moth Parade'), playCount: 23),
  (song: _song(7, 'Salt Window'), playCount: 1),
];
final _moreLike = HomeMoreLikeRow(
  seed: _song(1, 'Paper Kites Fly'),
  songs: [
    _song(8, 'Tin Garden'),
    // A "no artist" tag shows as the app's own "Unknown artist" (R2-F09).
    HomeSong(id: 9, mediaStoreId: 1009, title: 'Fern Static', artist: 'Unknown Artist'),
  ],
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
  mixReason: MixReasonKind.recentListening,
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

const _notAnalysed = HomeState(
  hasMusicAccess: true,
  songCount: 40,
  analysedSongCount: 0,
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
  late List<String> noMusicTaps;
  late FakeHomeLibraryLinks links;
  late FakeAnalysis analysis;
  late StreamController<LibraryProgressions> progressions;
  LibraryProgressions? lastProgressions;
  setUpAll(loadAppFonts);
  setUp(() {
    progressions = StreamController.broadcast();
    lastProgressions = null;
    host = FakeHomeHost();
    noMusicTaps = [];
    links = FakeHomeLibraryLinks();
    analysis = FakeAnalysis();
  });

  void sendProgressions(LibraryProgressions library) {
    lastProgressions = library;
    progressions.add(library);
  }

  /// As a database stream: the last ones come first.
  Stream<LibraryProgressions> watchProgressions() async* {
    if (lastProgressions case final last?) yield last;
    yield* progressions.stream;
  }

  Widget app(
    HomeState state, {
    Brightness brightness = Brightness.light,
    AppThemeChoice theme = AppThemeChoice.system,
    double textScale = 1,
    bool isAiOn = true,
    bool disableAnimations = false,
    List<int>? failures,
    bool looksInMusicAndDownload = true,
  }) => ProviderScope(
    overrides: [
      knownProgressionsProvider.overrideWithValue(realKnownProgressions),
      ownProgressionsProvider.overrideWith((ref) => Stream.value(const [])),
      libraryProgressionsProvider.overrideWith((ref) => watchProgressions()),
      detectedProgressionsProvider.overrideWith(
        (ref) => watchProgressions().map(
          (library) => (
            ids: library.songCountsByName.keys.toSet(),
            hasWaitingSongs: library.waitingSongIds.isNotEmpty,
          ),
        ),
      ),
      looksOnlyInMusicAndDownloadProvider.overrideWith((ref) async => looksInMusicAndDownload),
      homeViewModelProvider.overrideWith(() => _FixedHomeViewModel(state, failures ?? [0])),
      homeHostProvider.overrideWithValue(host),
      noMusicActionsProvider.overrideWithValue(
        NoMusicActions(
          chooseMusicFolder: (_) => noMusicTaps.add('folder'),
          scanAgain: (_) async => noMusicTaps.add('scan'),
        ),
      ),
      homeLibraryLinksProvider.overrideWithValue(links),
      aiEnabledProvider.overrideWithValue(isAiOn),
      ...analysis.overrides,
      libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
    ],
    child: themedApp(
      const HomePage(),
      brightness: brightness,
      theme: theme,
      textScale: textScale,
      disableAnimations: disableAnimations,
    ),
  );

  Future<void> show(WidgetTester tester, HomeState state, {bool isAiOn = true}) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app(state, isAiOn: isAiOn));
    await tester.pumpAndSettle();
  }

  /// While analysing, the bar's sheen loops, so `pumpAndSettle` would never return.
  Future<void> showAnalysing(
    WidgetTester tester,
    HomeState state, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app(state, brightness: brightness, textScale: textScale));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  final pageScroll = find.byWidgetPredicate(
    (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
  );

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 200, scrollable: pageScroll.first);
    await tester.pumpAndSettle();
  }

  // Fox is always light, so it has a light and a 200% text picture, no dark one.
  for (final variant in themeVariants.where((variant) => variant.brightness == Brightness.light)) {
    testWidgets('Fox: Home in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        app(
          _full,
          theme: AppThemeChoice.fox,
          textScale: variant.textScale,
          disableAnimations: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Recently played'), findsOneWidget);
      final file = 'goldens/home_fox_${variant.name.replaceAll(RegExp('[ %]+'), '_')}.png';
      await expectLater(find.byType(HomePage), matchesGoldenFile(file));
    });
  }

  for (final variant in themeVariants) {
    Future<void> showVariant(WidgetTester tester, HomeState state) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        app(state, brightness: variant.brightness, textScale: variant.textScale),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('history, favourites and Row 1 in ${variant.name}', (tester) async {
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
      expect(find.text('Unknown Artist'), findsNothing);
      expect(find.text('Unknown artist'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
    });

    testWidgets('sound mix rows in ${variant.name}', (tester) async {
      await showVariant(tester, _full);
      await scrollTo(tester, find.text('See all 3 mixes'));
      expect(find.text(_calmTitle), findsOneWidget);
      expect(find.text('Energetic · Neon'), findsOneWidget); // 1 song: no "& more"
      expect(find.text('31 songs · picked by sound'), findsOneWidget);
      expect(find.text('1 song · picked by sound'), findsOneWidget);
      expect(find.text('Sound close to your last songs, for this evening.'), findsOneWidget);
    });

    testWidgets('sound mix rows meet the tap-target guidelines in ${variant.name}', (tester) async {
      await showVariant(tester, _full);
      await scrollTo(tester, find.text('See all 3 mixes'));
      await expectAccessibleTapTargets(tester);
    });

    testWidgets('no history in ${variant.name}', (tester) async {
      await showVariant(tester, _noHistory);
      expect(find.text('Songs you play show here.'), findsOneWidget);
      await scrollTo(
        tester,
        find.text('Your most-played songs show here once you start listening.'),
      );
      expect(find.text('Tap the heart on any song to keep it here.'), findsOneWidget);
      expect(
        find.text('Your most-played songs appear here after a few days of listening.'),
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
      expect(noMusicTaps, ['scan', 'folder']);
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

  testWidgets('music access banner is not shown while access is on', (tester) async {
    await show(tester, _noHistory);
    expect(find.text('Music access was turned off'), findsNothing);
  });

  testWidgets('tapping a strip item plays its row from that song', (tester) async {
    await show(tester, _full);
    await scrollTo(tester, find.text('Quiet Engine'));
    // Out from under the top bar.
    await tester.drag(pageScroll.first, const Offset(0, 150));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quiet Engine'));
    expect(host.playCalls, hasLength(1));
    expect(host.playCalls.single.songIds, [4, 5]);
    expect(host.playCalls.single.startIndex, 1);
    expect(host.playCalls.single.listName, 'Favourites');
    expect(host.playCalls.single.source, ListSource.favourites, reason: 'names it in shuffle');
  });

  // User, 2026-12-29: "Same for recently played, etc... basically, unless I'm in a smart playlist /
  // playlist / folder... If I shuffle it should shuffle from all the songs I have".
  testWidgets('a song of Recently played, Most played or More like plays from the whole library', (
    tester,
  ) async {
    await show(tester, _full);
    tester.widget<HomeCarousel>(find.byType(HomeCarousel)).onPlay(1);
    for (final title in ['Salt Window', 'Tin Garden']) {
      await scrollTo(tester, find.text(title));
      // Out from under the top bar.
      await tester.drag(pageScroll.first, const Offset(0, 150));
      await tester.pumpAndSettle();
      await tester.tap(find.text(title));
    }
    expect(host.fromLibrarySongIds, [2, 7, 8]);
    expect(host.playCalls, isEmpty);
  });

  testWidgets('AI row ⋮ › Hide this row hides it; Undo brings it back', (tester) async {
    await show(tester, _full);
    await scrollTo(tester, find.text(_moreLikeTitle));
    await tester.tap(find.byTooltip('More for $_moreLikeTitle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hide this row'));
    await pumpMessage(tester);
    expect(find.text(_moreLikeTitle), findsNothing);
    expect(find.text('Tin Garden'), findsNothing);
    expect(find.text('“$_moreLikeTitle” hidden'), findsOneWidget);
    expect(find.text(_calmTitle), findsOneWidget); // only that row went

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text(_moreLikeTitle), findsOneWidget);
    expect(find.text('Tin Garden'), findsOneWidget);
  });

  testWidgets('a sound mix ⋮ › Hide this row on a full phone says that nothing was changed', (
    tester,
  ) async {
    await show(tester, _full);
    await scrollTo(tester, find.text(_calmTitle));
    final viewModel = ProviderScope.containerOf(
      tester.element(find.byType(HomePage)),
    ).read(homeViewModelProvider.notifier);
    (viewModel as _FixedHomeViewModel).isPhoneFull = true;
    await tester.tap(find.byTooltip('More for $_calmTitle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hide this row'));
    await pumpMessage(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Couldn’t save. Nothing was changed.'), findsOneWidget);
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('a sound mix ⋮ › Hide this row says so, with an Undo', (tester) async {
    await show(tester, _full);
    await scrollTo(tester, find.text(_calmTitle));
    await tester.tap(find.byTooltip('More for $_calmTitle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hide this row'));
    await pumpMessage(tester);
    final viewModel =
        ProviderScope.containerOf(
              tester.element(find.byType(HomePage)),
            ).read(homeViewModelProvider.notifier)
            as _FixedHomeViewModel;
    expect(viewModel.hiddenMix, _calmMix.mixIndex);
    expect(find.text('“$_calmTitle” hidden. It won’t come back on Home.'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(viewModel.hiddenMix, isNull);
  });

  testWidgets('no songs after Music was removed from the places: the text names no folder', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app(_noSongs, looksInMusicAndDownload: false));
    await tester.pumpAndSettle();
    expect(find.textContaining('looked in Music and Download'), findsNothing);
    expect(find.textContaining('The app found no songs in the places'), findsOneWidget);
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

  for (final variant in themeVariants) {
    testWidgets('analysis indicator while analysing (${variant.name})', (tester) async {
      final semantics = tester.ensureSemantics();
      analysis.progress = runningProgress(25, 40, minutesLeft: 75);
      await showAnalysing(
        tester,
        _full,
        brightness: variant.brightness,
        textScale: variant.textScale,
      );
      expect(find.text('25 of 40 songs analysed'), findsOneWidget);
      expect(find.text('About 1\u00A0h 15\u00A0min left'), findsOneWidget);
      expect(
        find.bySemanticsLabel('25 of 40 songs analysed\nAbout 1\u00A0h 15\u00A0min left'),
        findsOneWidget,
      );
      expect(find.text('Start now'), findsNothing);
      await expectAccessibleTapTargets(tester);

      // The row only shows the state: it does not open.
      expect(
        find.ancestor(of: find.text('25 of 40 songs analysed'), matching: find.byType(InkWell)),
        findsNothing,
      );
      semantics.dispose();
    });

    testWidgets('analysis indicator while waiting for charging (${variant.name})', (tester) async {
      analysis.progress = waitingProgress(25, 40);
      usePhoneWindow(tester);
      await tester.pumpWidget(
        app(_full, brightness: variant.brightness, textScale: variant.textScale),
      );
      await tester.pumpAndSettle(); // A waiting bar is still.
      expect(find.text('Paused · waiting for charging'), findsOneWidget);
      expect(find.text('25 of 40 songs done'), findsOneWidget);
      expect(find.textContaining('left'), findsNothing);
      await expectAccessibleTapTargets(tester);

      await tester.tap(find.text('Start now'));
      await pumpMessage(tester);
      expect(find.text('Analysing now, without waiting for charging'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(analysis.calls, ['startWithoutCharging', 'waitForCharging']);
    });
  }

  testWidgets('with no song done yet, the indicator says it is starting', (tester) async {
    analysis.progress = runningProgress(0, 40);
    await showAnalysing(tester, _full);
    expect(find.text('Starting to analyse 40 songs'), findsOneWidget);
    expect(find.text('Working out the time left'), findsOneWidget);
  });

  testWidgets('the indicator follows the analysis job as it changes', (tester) async {
    analysis.progress = waitingProgress(0, 40);
    usePhoneWindow(tester);
    await tester.pumpWidget(app(_full));
    await tester.pumpAndSettle();
    expect(find.text('Paused · waiting for charging'), findsOneWidget);
    expect(find.textContaining('songs done'), findsNothing); // None done yet.

    analysis.progress = runningProgress(3, 40);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('3 of 40 songs analysed'), findsOneWidget);
    expect(find.text('Working out the time left'), findsOneWidget);

    analysis.progress = runningProgress(4, 40, minutesLeft: 4);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('About 4\u00A0min left'), findsOneWidget);
    expect(find.text('Working out the time left'), findsNothing);

    analysis.progress = doneProgress(40);
    await tester.pumpAndSettle();
    expect(find.textContaining('Analysing'), findsNothing);
  });

  testWidgets('under "Remove animations" nothing moves, so Home settles', (tester) async {
    analysis.progress = runningProgress(0, 40);
    usePhoneWindow(tester);
    await tester.pumpWidget(app(_full, disableAnimations: true));
    await tester.pumpAndSettle();
    expect(find.text('Starting to analyse 40 songs'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  for (final (name, progress) in [
    ('done', doneProgress(40)),
    ('not running ("Not now")', notRunningProgress(25, 40)),
    ('paused by the user', notRunningProgress(25, 40, isPausedByUser: true)),
  ]) {
    testWidgets('no analysis indicator when analysis is $name', (tester) async {
      analysis.progress = progress;
      await show(tester, _full);
      expect(find.textContaining('Analysing'), findsNothing);
      expect(find.textContaining('Paused'), findsNothing);
      expect(find.textContaining('songs analysed'), findsNothing);
    });
  }

  testWidgets('"See all 3 mixes" opens all mixes; a mix title opens its mix', (tester) async {
    await show(tester, _full);
    await scrollTo(tester, find.text('See all 3 mixes'));
    await tester.tap(find.text('See all 3 mixes'));
    expect(host.openAllMixesCount, 1);
    await scrollTo(tester, find.text(_calmTitle));
    await tester.tap(find.text(_calmTitle));
    expect(host.openedMixIndexes, [4]);
  });

  testWidgets('AI switch off hides the analysis indicator and AI rows', (tester) async {
    analysis.progress = waitingProgress(25, 40);
    await show(tester, _full, isAiOn: false);
    await scrollTo(tester, find.text('Moth Parade'));
    await tester.drag(pageScroll.first, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.textContaining('Paused'), findsNothing);
    expect(find.text(_moreLikeTitle), findsNothing);
    expect(find.text(_calmTitle), findsNothing);
    expect(find.text('See all 3 mixes'), findsNothing);
  });

  group('Your library', () {
    final withFolders = HomeState(
      hasMusicAccess: true,
      songCount: 40,
      folderCount: 7,
      analysedSongCount: 25,
      recentlyPlayed: _recent,
      favourites: _favourites,
      favouriteCount: 5,
      mostPlayed: _mostPlayed,
      hasHistory: true,
    );

    testWidgets('the tiles show the song and folder counts and meet tap targets', (tester) async {
      await show(tester, withFolders);
      await scrollTo(tester, find.text('Your hearts'));
      expect(find.text('Your library'), findsOneWidget);
      expect(find.text('Shuffle all'), findsOneWidget);
      expect(find.text('40 songs'), findsOneWidget);
      expect(find.text('7 folders'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
    });

    testWidgets('screen reader: the tiles and the small song cards are buttons', (tester) async {
      await show(tester, withFolders);
      final tile = tester.getSemantics(find.text('Shuffle all'));
      expect(tile, isSemantics(isButton: true, hasTapAction: true));
      expect(tile.label, startsWith('Shuffle all, '));
      await scrollTo(tester, find.text('Moth Parade'));
      final card = tester.getSemantics(find.text('Moth Parade'));
      expect(card, isSemantics(isButton: true, hasTapAction: true));
      expect(card.label, 'Play Moth Parade\n23 plays');
    });

    testWidgets('Shuffle all, Favourites and Folders reach the app', (tester) async {
      await show(tester, withFolders);
      await scrollTo(tester, find.text('Your hearts'));
      await tester.tap(find.text('Shuffle all'));
      await tester.tap(find.text('Your hearts'));
      await tester.tap(find.text('7 folders'));
      await tester.pumpAndSettle();
      expect(host.shuffleAllCount, 1);
      expect(links.openFavouritesCount, 1);
      expect(links.openFoldersCount, 1);
    });

    testWidgets('an empty Favourites section opens Favourites from its heading and its note', (
      tester,
    ) async {
      await show(tester, _noHistory);
      final note = find.text('Tap the heart on any song to keep it here.');
      await scrollTo(tester, note);
      await tester.tap(note);
      await tester.tap(find.byIcon(AppIcons.favorite).first);
      expect(links.openFavouritesCount, 2);
      final semantics = tester.ensureSemantics();
      expect(tester.getSemantics(note), isSemantics(isButton: true, hasTapAction: true));
      expect(
        find.descendant(
          of: find.byType(SmallSectionHeader),
          matching: find.byIcon(AppIcons.chevronRight),
        ),
        findsOneWidget,
        reason: 'Favourites leads on, Most played does not',
      );
      semantics.dispose();
    });

    testWidgets('the heading of a Favourites section with songs opens Favourites, a song plays', (
      tester,
    ) async {
      await show(tester, withFolders);
      await scrollTo(tester, find.text('Copper Sky'));
      await tester.tap(find.byIcon(AppIcons.favorite).first);
      expect(links.openFavouritesCount, 1);
      await tester.tap(find.text('Copper Sky'));
      await tester.pumpAndSettle();
      expect(links.openFavouritesCount, 1);
      expect(host.playCalls.single.listName, 'Favourites');
    });

    testWidgets(
      'Chord progressions says how many songs have, and opens the page that says the same',
      (tester) async {
        final semantics = tester.ensureSemantics();
        await show(tester, withFolders);
        await scrollTo(tester, find.text('7 folders'));
        Finder tile(String label) => find.bySemanticsLabel(label);

        expect(tile('Chord progressions'), findsOneWidget, reason: 'nothing is read yet');
        final height = tester.getSize(find.byType(HomeLibraryTiles)).height;
        Future<void> read(LibraryProgressions library) async {
          sendProgressions(library);
          await tester.pumpAndSettle();
          expect(tester.getSize(find.byType(HomeLibraryTiles)).height, height);
        }

        await read(const LibraryProgressions(namesBySongId: {}, waitingSongIds: {1}));
        expect(tile('Chord progressions'), findsOneWidget, reason: 'song 1 may have one');
        expect(find.text('None yet'), findsNothing);
        await read(const LibraryProgressions(namesBySongId: {1: {}}));
        expect(tile('Chord progressions, None yet'), findsOneWidget);
        // A loop without a usual name does not count, as on the page.
        await read(
          const LibraryProgressions(
            namesBySongId: {
              1: {'axis', 'fifties'},
              2: {'axis', 'loop-1-4-6m-5'},
            },
            waitingSongIds: {3},
          ),
        );
        expect(tile('Chord progressions, 2 in your songs'), findsOneWidget);
        await expectAccessibleTapTargets(tester);

        await tester.tap(find.text('2 in your songs'));
        await tester.pumpAndSettle();
        expect(find.byType(ChordProgressionsPage), findsOneWidget);
        expect(find.textContaining('2 known chord progressions detected.'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('2 in your songs').hitTestable(), findsOneWidget);
        semantics.dispose();
      },
    );

    testWidgets('the progressions are read only once Home is drawn', (tester) async {
      usePhoneWindow(tester, size: const Size(412, 3000));
      await tester.pumpWidget(app(withFolders));
      while (find.text('Shuffle all').evaluate().isEmpty) {
        expect(progressions.hasListener, isFalse);
        await tester.pump();
      }
      expect(progressions.hasListener, isFalse);
      await tester.pumpAndSettle();
      expect(progressions.hasListener, isTrue);
    });

    for (final (name, count, textScale) in [
      ('tiles-100', 10, 1.0),
      ('tiles-200', 10, 2.0),
      ('tiles-none-100', 0, 1.0),
      ('tiles-none-200', 0, 2.0),
    ]) {
      testWidgets('two by two at 360 wide while words fit: $name', (tester) async {
        usePhoneWindow(tester, size: const Size(360, 780));
        await tester.pumpWidget(app(withFolders, textScale: textScale));
        final named = realKnownProgressions.where((known) => known.hasUsualName);
        sendProgressions(
          LibraryProgressions(
            namesBySongId: {
              1: {for (final known in named) known.name}.take(count).toSet(),
            },
          ),
        );
        await tester.pumpAndSettle();
        await scrollTo(tester, find.text('7 folders'));
        final box = find.byType(HomeLibraryTiles);
        await Scrollable.ensureVisible(tester.element(box), alignment: 0.5);
        await tester.pumpAndSettle();
        final shuffle = tester.getTopLeft(find.byIcon(AppIcons.shuffle));
        final folders = tester.getTopLeft(find.byIcon(AppIcons.folder));
        final chords = tester.getTopLeft(find.byIcon(AppIcons.repeat));
        expect(folders.dx, shuffle.dx);
        if (textScale == 1) {
          expect(chords.dy, folders.dy);
          expect(chords.dx, greaterThan(180));
        } else {
          expect(chords.dx, folders.dx, reason: '"progressions" would break beside another tile');
        }
        final title = tester.renderObject<RenderParagraph>(find.text('Chord progressions'));
        expect(title.getMinIntrinsicWidth(double.infinity), lessThanOrEqualTo(title.size.width));
        expect(find.text(count == 0 ? 'None yet' : '$count in your songs'), findsOneWidget);
        await savePicture(tester, name);
      });
    }

    testWidgets('with the AI features off the tiles stay and the map has no card', (tester) async {
      await show(tester, withFolders, isAiOn: false);
      await scrollTo(tester, find.text('Shuffle all'));
      expect(find.text('Your library'), findsOneWidget);
      expect(find.byType(MusicMapHomeCard, skipOffstage: false), findsNothing);
    });

    testWidgets('an empty library has no card of the map', (tester) async {
      await show(tester, _noSongs);
      expect(find.byType(MusicMapHomeCard, skipOffstage: false), findsNothing);
    });

    testWidgets('the card of the map says what it waits for', (tester) async {
      await show(tester, _notAnalysed);
      await scrollTo(tester, find.text('Map of your music'));
      expect(find.text('Starts once songs are analysed'), findsOneWidget);
      expect(find.textContaining('little town'), findsNothing);
    });

    for (final variant in themeVariants) {
      testWidgets('the card of the map is one button, words whole: ${variant.name}', (
        tester,
      ) async {
        usePhoneWindow(tester, size: const Size(320, 640));
        await tester.pumpWidget(
          app(withFolders, brightness: variant.brightness, textScale: variant.textScale),
        );
        await tester.pumpAndSettle();
        await scrollTo(tester, find.byType(MusicMapHomeCard));
        await tester.drag(pageScroll.first, const Offset(0, -2000));
        await tester.pumpAndSettle();
        const title = 'Map of your music';
        const line = 'Your music as a little town. Tap a neighbourhood to hear it.';
        expect(tester.takeException(), isNull);
        final handle = tester.ensureSemantics();
        expect(
          tester.getSemantics(find.bySemanticsLabel('$title, $line')),
          isSemantics(isButton: true, hasTapAction: true, label: '$title, $line'),
        );
        expect(find.bySemanticsLabel(title), findsNothing);
        expect(find.bySemanticsLabel(line), findsNothing);
        handle.dispose();
        // The longest word has room, so it does not break.
        final words = tester.renderObject<RenderParagraph>(find.text(line));
        expect(words.getMinIntrinsicWidth(double.infinity), lessThanOrEqualTo(words.size.width));
        await expectAccessibleTapTargets(tester);
      });
    }
  });

  testWidgets('the mix reason names the style most of the last songs share', (tester) async {
    await show(
      tester,
      HomeState(
        hasMusicAccess: true,
        songCount: 40,
        analysedSongCount: 25,
        recentlyPlayed: _recent,
        favourites: _favourites,
        favouriteCount: 5,
        mostPlayed: _mostPlayed,
        hasHistory: true,
        mixRows: [_calmMix],
        mixCount: 3,
        mixReason: MixReasonKind.recentListeningLateNight,
        recentStyle: 'K-pop',
      ),
    );
    await scrollTo(tester, find.text('See all 3 mixes'));
    expect(find.text('Calmer mixes for late at night, after your K-pop songs.'), findsOneWidget);
  });
}
