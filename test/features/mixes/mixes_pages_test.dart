import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/mix_card.dart' show MixCard;
import 'package:music_player/core/widgets/song_row.dart';
import 'package:music_player/features/mixes/all_sound_mixes_page.dart';
import 'package:music_player/features/mixes/mixes_host.dart';
import 'package:music_player/core/format/mix_reason.dart';
import 'package:music_player/features/mixes/mixes_view_model.dart';
import 'package:music_player/features/mixes/sound_mix_page.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../delete_test_kit.dart';

/// A made-up song row (the pages only read it).
Song _song(int id, String title) => Song(
  id: id,
  mediaStoreId: id,
  path: '/storage/emulated/0/Music/Test/song $id.mp3',
  relativePath: 'Music/Test/',
  fileName: 'song $id.mp3',
  title: title,
  artist: 'Made-Up Artist $id',
  album: 'Made-Up Album',
  albumArtist: 'Made-Up Artist $id',
  albumId: 1,
  durationMs: 200000 + id * 1000,
  sizeBytes: 4000000,
  mimeType: 'audio/mpeg',
  dateAddedSec: 1700000000,
  dateModifiedSec: 1700000000,
  isMissing: false,
);

final _energeticSongs = [
  _song(1, 'Paper Lanterns'),
  _song(2, 'Glass River'),
  _song(3, 'Night Market'),
  _song(4, 'Slow Tide'),
];
final _calmSongs = [_song(11, 'Moon Pool'), _song(12, 'Quiet Harbour')];

const _energeticTitle = 'Energetic · Paper Lanterns, Glass River & more';

/// Both of its 2 songs are named, so no "& more".
const _calmTitle = 'Calm · Moon Pool, Quiet Harbour';

MixView _energeticMix({bool isOnHome = true}) => MixView(
  mixIndex: 0,
  mood: MixMood.energetic,
  names: const ['Paper Lanterns', 'Glass River'],
  songIds: [for (final song in _energeticSongs) song.id],
  singingCount: 3,
  exampleSongs: _energeticSongs.sublist(0, 3),
  styleGuesses: const [MixGuess(LabelKind.style, 'Pop---K-pop', 4)],
  languageGuesses: const [MixGuess(LabelKind.language, 'ko', 3)],
  isOnHome: isOnHome,
);

MixView _calmMix() => MixView(
  mixIndex: 1,
  mood: MixMood.calm,
  names: const ['Moon Pool', 'Quiet Harbour'],
  songIds: [for (final song in _calmSongs) song.id],
  singingCount: 0,
  exampleSongs: _calmSongs,
  styleGuesses: const [],
  languageGuesses: const [],
  isOnHome: false,
);

final _twoMixes = MixesState(groupedSongCount: 6, onHome: [_energeticMix()], others: [_calmMix()]);

/// The view model with a fixed result, or an error when [state] is null.
class _FixedMixes extends MixesViewModel {
  _FixedMixes(this.fixed, this.builds);

  final MixesState? fixed;
  final List<int> builds;

  @override
  Future<MixesState> build() async {
    builds.add(1);
    final fixed = this.fixed;
    if (fixed == null) throw StateError('made-up load failure');
    return fixed;
  }
}

/// The error a host throws when the song is the one playing now.
class _SongIsPlaying implements Exception {}

/// Records every call the mix pages make on the player host.
class _RecordingMixesHost implements MixesHost {
  final List<
    ({
      List<int> songIds,
      String listName,
      int startIndex,
      bool shuffle,
      bool withOptions,
      ListSource source,
      int? listId,
    })
  >
  played = [];

  final List<int> playNextCalls = [];
  int undoCount = 0;

  /// Song ids for which play next fails with "playing now".
  Set<int> playingNow = {};

  final List<(String, List<int>)> exported = [];

  @override
  void exportMix(BuildContext context, {required String title, required List<int> songIds}) =>
      exported.add((title, songIds));

  @override
  Future<void> playSongs(
    List<int> songIds, {
    required String listName,
    int startIndex = 0,
    required ListSource source,
    int? listId,
  }) async => played.add((
    songIds: songIds,
    listName: listName,
    startIndex: startIndex,
    shuffle: false,
    withOptions: false,
    source: source,
    listId: listId,
  ));

  @override
  Future<void> shuffleSongs(
    BuildContext context,
    List<int> songIds, {
    required String listName,
    bool withOptions = false,
    required ListSource source,
    int? listId,
  }) async => played.add((
    songIds: songIds,
    listName: listName,
    startIndex: 0,
    shuffle: true,
    withOptions: withOptions,
    source: source,
    listId: listId,
  ));

  @override
  Future<Future<void> Function()> playNext(int songId) async {
    if (playingNow.contains(songId)) throw _SongIsPlaying();
    playNextCalls.add(songId);
    return () async => undoCount++;
  }

  @override
  Future<Future<void> Function()> addToEnd(int songId) async =>
      () async => undoCount++;

  @override
  bool isSongPlayingError(Object error) => error is _SongIsPlaying;
}

void main() {
  late _RecordingMixesHost host;
  late List<int> builds;
  late FakePlayerService player;

  setUpAll(loadAppFonts);
  setUp(() {
    host = _RecordingMixesHost();
    builds = [];
    player = FakePlayerService(); // Empty queue: it never starts a timer.
    addTearDown(player.dispose);
  });

  Widget app(
    Widget page, {
    MixesState? state,
    bool songsFail = false,
    List<Song>? songs,
    Brightness brightness = Brightness.light,
    double textScale = 1,
    List<Override> overrides = const [],
  }) => ProviderScope(
    overrides: [
      ...overrides,
      mixesViewModelProvider.overrideWith(() => _FixedMixes(state, builds)),
      soundMixSongsProvider.overrideWith((ref, mixIndex) async {
        if (songsFail) throw StateError('made-up load failure');
        return songs ?? (mixIndex == 0 ? _energeticSongs : _calmSongs);
      }),
      mixesHostProvider.overrideWithValue(host),
      playerServiceProvider.overrideWithValue(player),
      libraryServiceProvider.overrideWithValue(FakeLibraryService()),
    ],
    child: themedApp(page, brightness: brightness, textScale: textScale, disableAnimations: true),
  );

  testWidgets('a mix hidden from Home has its own section with "Show on Home again"', (
    tester,
  ) async {
    usePhoneWindow(tester, size: const Size(412, 1200));
    final mix = _calmMix();
    await tester.pumpWidget(
      app(
        const AllSoundMixesPage(),
        state: MixesState(
          groupedSongCount: 6,
          onHome: [_energeticMix()],
          others: const [],
          hidden: [
            MixView(
              mixIndex: mix.mixIndex,
              mood: mix.mood,
              names: mix.names,
              songIds: mix.songIds,
              singingCount: mix.singingCount,
              exampleSongs: mix.exampleSongs,
              styleGuesses: mix.styleGuesses,
              languageGuesses: mix.languageGuesses,
              isOnHome: false,
              hiddenCode: 'code',
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Hidden from Home'), findsOneWidget);
    final card = tester.getRect(find.byType(MixCard).last);
    final button = tester.getRect(find.text('Show on Home again'));
    expect(button.top, greaterThan(card.bottom - 10), reason: 'under the hidden card');
    await expectAccessibleTapTargets(tester);
    await tester.tap(find.text('Show on Home again'));
    await tester.pumpAndSettle();
    expect(find.textContaining('can show on Home again'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
  });

  for (final variant in themeVariants) {
    testWidgets('Sound mixes page in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        app(
          const AllSoundMixesPage(),
          state: _twoMixes,
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('All sound mixes'), findsNWidgets(2), reason: 'large, and in the bar');
      expect(find.text(_energeticTitle), findsOneWidget);
      // With no plays yet, the line under "On Home now" says the mixes come from the library.
      expect(find.text('Picked by sound from your library.'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
      await tester.scrollUntilVisible(find.text(_calmTitle), 300);
      await tester.pumpAndSettle();
      await expectAccessibleTapTargets(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Sound mix page in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        app(
          const SoundMixPage(mixIndex: 0),
          state: _twoMixes,
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Paper Lanterns, Glass River & more'), findsWidgets);
      await expectAccessibleTapTargets(tester);
      await tester.scrollUntilVisible(find.text('Slow Tide'), 300);
      await tester.pumpAndSettle();
      await expectAccessibleTapTargets(tester);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('while a mix slides in only the rows on the screen are built, then the next ones', (
    tester,
  ) async {
    const screenHeight = 900.0;
    usePhoneWindow(tester, size: const Size(412, screenHeight));
    final songs = [for (var i = 1; i <= 40; i++) _song(i, 'Made-up title $i')];
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(soundMixRoute(0)),
            child: const Text('Open the mix'),
          ),
        ),
        state: _twoMixes,
        songs: songs,
      ),
    );
    await tester.tap(find.text('Open the mix'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final rows = find.byType(SongRow, skipOffstage: false);
    double lowest() => tester.getRect(rows.last).bottom;
    final builtWhileOpening = tester.widgetList(rows).length;
    expect(builtWhileOpening, greaterThan(2));
    expect(tester.getRect(rows.last).top, lessThan(screenHeight));
    expect(lowest(), greaterThanOrEqualTo(screenHeight), reason: 'the screen is full');

    await tester.pumpAndSettle();
    expect(tester.widgetList(rows).length, greaterThan(builtWhileOpening));
    expect(lowest(), greaterThan(screenHeight + 200));
  });

  testWidgets('Sound mixes lists On Home first, then the others with a count', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app(const AllSoundMixesPage(), state: _twoMixes));
    await tester.pumpAndSettle();
    expect(
      find.text('Your 6 songs, grouped on your phone by how they sound. Each song is in one mix.'),
      findsOneWidget,
    );
    final onHome = tester.getTopLeft(find.text('On Home now').first).dy;
    final more = tester.getTopLeft(find.text('More mixes')).dy;
    final energetic = tester.getTopLeft(find.text(_energeticTitle)).dy;
    final calm = tester.getTopLeft(find.text(_calmTitle)).dy;
    expect(onHome, lessThan(energetic));
    expect(energetic, lessThan(more));
    expect(more, lessThan(calm));
    expect(find.text('Sounds like K-pop · mostly Korean'), findsOneWidget);
  });

  testWidgets('tapping a mix opens its page', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app(const AllSoundMixesPage(), state: _twoMixes));
    await tester.pumpAndSettle();
    await tester.tap(find.text(_energeticTitle));
    await tester.pumpAndSettle();
    expect(find.byType(SoundMixPage), findsOneWidget);
    expect(find.text('4 songs · 3 with singing · picked by sound'), findsOneWidget);
    // Also beside Shuffle and Play, as designed.
    expect(find.text('4 songs'), findsOneWidget);
    expect(find.text('K-pop'), findsOneWidget);
    expect(find.text('Korean'), findsOneWidget);
  });

  testWidgets('no mixes shows the empty state', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      app(
        const AllSoundMixesPage(),
        state: const MixesState(groupedSongCount: 0, onHome: [], others: []),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No sound mixes yet'), findsOneWidget);
    expect(find.text('Sound mixes show here once your songs are analysed.'), findsOneWidget);
    await expectAccessibleTapTargets(tester);
  });

  testWidgets('a load error offers Try again, which loads again', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app(const AllSoundMixesPage()));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't load the sound mixes"), findsOneWidget);
    await expectAccessibleTapTargets(tester);
    final buildsBefore = builds.length;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(builds.length, buildsBefore + 1);
  });

  testWidgets('the mix page shows the error state when its songs fail to load', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      app(const SoundMixPage(mixIndex: 0), state: _twoMixes, songsFail: true),
    );
    await tester.pumpAndSettle();
    expect(find.text("Couldn't load the sound mixes"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('a mix that is gone shows the error state', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app(const SoundMixPage(mixIndex: 7), state: _twoMixes));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't load the sound mixes"), findsOneWidget);
  });

  group('playing from a mix page', () {
    Future<void> openMix(WidgetTester tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(app(const SoundMixPage(mixIndex: 0), state: _twoMixes));
      await tester.pumpAndSettle();
    }

    final allIds = [for (final song in _energeticSongs) song.id];

    /// One playSongs call with every song of the mix, named by its mood only ("Playing from").
    void expectPlayedOnce({
      required int startIndex,
      required bool shuffle,
      bool withOptions = false,
    }) {
      expect(host.played, hasLength(1));
      final call = host.played.single;
      expect(call.songIds, allIds);
      expect(call.listName, 'Energetic');
      expect(call.startIndex, startIndex);
      expect(call.shuffle, shuffle);
      expect(call.withOptions, withOptions);
      // So "Playing from" opens this mix's page.
      expect(call.source, ListSource.mix);
      expect(call.listId, 0);
    }

    testWidgets('Play plays every song in order, playing from the mix\'s mood name', (
      tester,
    ) async {
      await openMix(tester);
      await tester.tap(find.text('Play'));
      await tester.pump();
      expectPlayedOnce(startIndex: 0, shuffle: false);
    });

    testWidgets('Shuffle comes first and Play is at the end, as on every list page', (
      tester,
    ) async {
      await openMix(tester);
      final play = tester.getCenter(find.text('Play')).dx;
      final shuffle = tester.getCenter(find.bySemanticsLabel('Shuffle')).dx;
      expect(shuffle, lessThan(play));
    });

    testWidgets('Shuffle plays every song shuffled', (tester) async {
      await openMix(tester);
      await tester.tap(find.bySemanticsLabel('Shuffle'));
      await tester.pump();
      expectPlayedOnce(startIndex: 0, shuffle: true);
    });

    testWidgets('Shuffle\'s ▾ asks for the Shuffle sheet first', (tester) async {
      await openMix(tester);
      await tester.tap(find.bySemanticsLabel('More ways to shuffle'));
      await tester.pump();
      expectPlayedOnce(startIndex: 0, shuffle: true, withOptions: true);
    });

    testWidgets('the ⋮ at the top has only Export', (tester) async {
      await openMix(tester);
      await tester.tap(find.byIcon(AppIcons.moreVert).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Export'));
      await tester.pumpAndSettle();
      expect(host.exported.single.$2, [for (final song in _energeticSongs) song.id]);
      expect(find.text('Settings'), findsNothing);
    });

    testWidgets('tapping a song plays the whole mix from that song', (tester) async {
      await openMix(tester);
      await tester.scrollUntilVisible(find.text('Night Market'), 200);
      await tester.tap(find.text('Night Market'));
      await tester.pump();
      expectPlayedOnce(startIndex: 2, shuffle: false);
    });

    testWidgets('⋮ › Play next names the song, with an Undo that runs the undo (R3-B02)', (
      tester,
    ) async {
      await openMix(tester);
      await tester.scrollUntilVisible(find.byTooltip('More for Glass River'), 200);
      await tester.tap(find.byTooltip('More for Glass River'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Play next'));
      await tester.pumpAndSettle();
      expect(host.playNextCalls, [2]);
      expect(find.text('“Glass River” plays next'), findsOneWidget);
      expect(host.undoCount, 0);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(host.undoCount, 1);
    });

    testWidgets('⋮ › Delete from phone (last) passes the song and the mix list', (tester) async {
      final deletes = DeleteRecorder();
      usePhoneWindow(tester);
      await tester.pumpWidget(
        app(const SoundMixPage(mixIndex: 0), state: _twoMixes, overrides: [deletes.override]),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.byTooltip('More for Glass River'), 200);
      await tester.tap(find.byTooltip('More for Glass River'));
      await tester.pumpAndSettle();
      expect(openMenuLabels(), ['Play next', 'Add to end of queue', 'Delete from phone']);
      await tester.tap(find.text('Delete from phone'));
      await tester.pumpAndSettle();
      expect(deletes.calls, ['[2] place:(mix, 0) $allIds']);
      expect(host.playNextCalls, isEmpty);
    });

    testWidgets('Play next on the song playing now says so', (tester) async {
      host.playingNow = {2};
      await openMix(tester);
      await tester.scrollUntilVisible(find.byTooltip('More for Glass River'), 200);
      await tester.tap(find.byTooltip('More for Glass River'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Play next'));
      await tester.pumpAndSettle();
      expect(host.playNextCalls, isEmpty);
      expect(find.text('This song is playing now'), findsOneWidget);
      expect(find.text('Undo'), findsNothing);
      expect(find.textContaining('plays next'), findsNothing);
    });
  });

  testWidgets('the line under "On Home now" names the style of the last songs', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      app(
        const AllSoundMixesPage(),
        state: MixesState(
          groupedSongCount: 6,
          onHome: [_energeticMix()],
          others: [_calmMix()],
          reason: (
            kind: MixReasonKind.recentListening,
            recentStyle: 'K-pop',
            partOfDay: PartOfDay.evening,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sound close to your last K-pop songs, for this evening.'), findsOneWidget);
  });
}
