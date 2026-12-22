import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart' show AppLifecycleState, FlutterError, FlutterErrorDetails;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/lyrics/lyrics_http.dart';
import 'package:music_player/data/lyrics/lyrics_models.dart';
import 'package:music_player/data/lyrics/lyrics_settings.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/now_playing/lyrics/lyrics_position.dart';
import 'package:music_player/features/now_playing/lyrics/lyrics_view_model.dart';

import 'lyrics_test_kit.dart';
import 'now_playing_test_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late List<int> ids;
  late LyricsFakes fakes;
  late ProviderContainer container;

  /// Song 1 of [madeUpTitles]; its media store id is 1.
  late int songId;
  const mediaStoreId = 1;

  /// [lrc]: the song's `.lrc` file on the phone.
  Future<void> start({bool isOnlineOn = false, String? lrc, bool listens = true}) async {
    (db, ids) = await nowPlayingDatabase(analysed: const []);
    songId = ids.first;
    fakes = LyricsFakes(isOnlineOn: isOnlineOn);
    if (lrc != null) fakes.lrcFile(mediaStoreId, lrc);
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 6)),
        ...fakes.overrides,
      ],
    );
    // Keeps the view model alive between reads, like the open lyrics view does.
    if (listens) container.listen(lyricsViewProvider(songId), (_, _) {});
    // The switches load from the settings file before the user can tap.
    container.read(lyricsSettingsProvider);
    await Future<void>.delayed(Duration.zero);
  }

  tearDown(() async {
    container.dispose();
    fakes.dispose();
    await db.close();
  });

  /// Database news and the reads after it.
  Future<void> settled() => Future<void>.delayed(const Duration(milliseconds: 50));

  Future<LyricsViewState> view() => container.read(lyricsViewProvider(songId).future);
  LyricsViewModel viewModel() => container.read(lyricsViewProvider(songId).notifier);

  test('lyrics on the phone show without any online request', () async {
    await start(isOnlineOn: true, lrc: madeUpLrc);
    final state = await view() as LyricsShown;
    expect(state.lyrics, isA<SyncedLyrics>());
    expect(state.lyrics.source, LyricsSource.lrcFile);
    expect(state.isFromLrclib, isFalse);
    expect(fakes.http.requests, isEmpty);
  });

  test('no lyrics and nothing looked up yet: "Find lyrics online" waits for a tap', () async {
    await start(isOnlineOn: true);
    expect(await view(), const LyricsMissing(OnlineLookup.notSearched));
    expect(fakes.http.requests, isEmpty);
  });

  test('with online lyrics off, a lookup sends nothing', () async {
    await start();
    expect(await view(), const LyricsMissing(OnlineLookup.notSearched));
    await viewModel().findOnline();
    expect(fakes.http.requests, isEmpty);
    expect(await view(), const LyricsMissing(OnlineLookup.notSearched));
  });

  test('found synced lyrics replace the no-lyrics state and come from LRCLIB', () async {
    await start(isOnlineOn: true);
    await view();
    fakes.http.answer(200, lrclibAnswer(synced: madeUpLrc, plain: madeUpPlain));
    await viewModel().findOnline();
    final state = await view() as LyricsShown;
    expect(state.lyrics.isSynced, isTrue);
    expect(state.isFromLrclib, isTrue);
    expect(fakes.http.requests, hasLength(1));
  });

  test('found plain lyrics show as plain lyrics', () async {
    await start(isOnlineOn: true);
    await view();
    fakes.http.answer(200, lrclibAnswer(plain: madeUpPlain));
    await viewModel().findOnline();
    final state = await view() as LyricsShown;
    expect(state.lyrics, isA<PlainLyrics>());
  });

  test('not found, then "Search again" asks LRCLIB again', () async {
    await start(isOnlineOn: true);
    await view();
    fakes.http.answer(404, '{"name":"TrackNotFound"}');
    fakes.http.answer(200, '[]');
    fakes.http.answer(200, '[]');
    fakes.http.answer(200, '[]');
    await viewModel().findOnline();
    expect(await view(), const LyricsMissing(OnlineLookup.notFound));

    fakes.http.answer(200, lrclibAnswer(synced: madeUpLrc));
    await viewModel().findOnline(isAgain: true);
    expect(await view(), isA<LyricsShown>());
    expect(fakes.http.requests, hasLength(5));
  });

  test('a remembered "not found" shows when the view opens again', () async {
    await start(isOnlineOn: true);
    await view();
    fakes.http.answer(200, lrclibAnswer(instrumental: true));
    await viewModel().findOnline();
    expect(await view(), const LyricsMissing(OnlineLookup.instrumental));
    container.invalidate(lyricsViewProvider(songId));
    expect(await view(), const LyricsMissing(OnlineLookup.instrumental));
  });

  test('no internet and an unreachable LRCLIB each have their own state', () async {
    await start(isOnlineOn: true);
    await view();
    fakes.http.fail(LyricsHttpFailure.noInternet);
    await viewModel().findOnline();
    expect(await view(), const LyricsMissing(OnlineLookup.noInternet));
    fakes.http.answer(503, 'busy');
    await viewModel().findOnline();
    expect(await view(), const LyricsMissing(OnlineLookup.unreachable));
  });

  group('while the lyrics are open', () {
    String words(LyricsViewState? state) => switch (state) {
      LyricsShown(lyrics: SyncedLyrics(:final lines)) => lines.map((line) => line.text).join('/'),
      LyricsShown(lyrics: PlainLyrics(:final lines)) => lines.join('/'),
      LyricsMissing(:final lookup) => lookup.name,
      null => 'loading',
    };
    String shown() => words(container.read(lyricsViewProvider(songId)).value);
    Future<void> change(SongsCompanion row) async {
      await container.read(libraryRepositoryProvider).updateSongRows({songId: row});
      await settled();
    }

    test('Edit tags shows the new lyrics, with no empty moment', () async {
      await start(lrc: '[00:01.00]Old words');
      await view();
      final states = <String>[];
      container.listen(lyricsViewProvider(songId), (_, next) {
        states.add(next.isLoading && !next.hasValue ? 'empty' : words(next.value));
      });
      fakes.lrcFile(mediaStoreId, '[00:01.00]New words');
      await change(const SongsCompanion(genre: Value('Made-up')));
      expect(states, ['New words']);
      // The same words again: nothing to draw again.
      await change(const SongsCompanion(genre: Value('Other')));
      expect(states, ['New words']);
    });

    test('lyrics of another title go, and come back with it; so after a trim', () async {
      await start(isOnlineOn: true);
      await view();
      fakes.http.answer(200, lrclibAnswer(plain: 'Found words'));
      await viewModel().findOnline();
      expect(shown(), 'Found words');
      final song = (await container.read(libraryRepositoryProvider).songsByIds([songId])).single;
      await change(const SongsCompanion(title: Value('Edited')));
      expect(shown(), 'notSearched');
      await change(SongsCompanion(title: Value(song.title)));
      expect(shown(), 'Found words');
      await change(const SongsCompanion(durationMs: Value(90000)));
      expect(shown(), 'notSearched');
    });

    test('a lyrics file that came while the app was away shows on return', () async {
      await start();
      await view();
      fakes.lrcFile(mediaStoreId, '[00:01.00]New words');
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(state);
      }
      await settled();
      expect(shown(), 'New words');
    });

    test('"No internet" stays after a change that is not about the lookup', () async {
      await start(isOnlineOn: true);
      await view();
      fakes.http.fail(LyricsHttpFailure.noInternet);
      await viewModel().findOnline();
      await change(const SongsCompanion(genre: Value('Made-up')));
      expect(shown(), 'noInternet');
      await change(const SongsCompanion(title: Value('Edited')));
      expect(shown(), 'notSearched');
    });

    test('a lookup whose song got another title meanwhile shows nothing of the old one', () async {
      await start(isOnlineOn: true);
      await view();
      fakes.http
        ..onRequest = () async {
          await change(const SongsCompanion(title: Value('Edited')));
          expect(shown(), 'searching');
        }
        ..answer(200, lrclibAnswer(plain: 'Found words'));
      await viewModel().findOnline();
      expect(shown(), 'notSearched');
    });

    test('a lookup finds its way into a view that was closed and opened again', () async {
      final errors = <FlutterErrorDetails>[];
      final oldOnError = FlutterError.onError;
      FlutterError.onError = errors.add;
      addTearDown(() => FlutterError.onError = oldOnError);
      await start(isOnlineOn: true, listens: false);
      final open = container.listen(lyricsViewProvider(songId), (_, _) {});
      await view();
      fakes.http
        ..onRequest = () async {
          open.close();
          await settled();
          container.listen(lyricsViewProvider(songId), (_, _) {});
          await view();
          expect(shown(), 'notSearched');
        }
        ..answer(200, lrclibAnswer(plain: 'Found words'));
      await viewModel().findOnline();
      await settled();
      expect(errors, isEmpty);
      expect(shown(), 'Found words');
    });

    test('switched off during a lookup: ready for another one, no error', () async {
      await start(isOnlineOn: true);
      await view();
      fakes.http
        ..onRequest = () async {
          await container.read(lyricsSettingsProvider.notifier).setOnlineLookup(false);
        }
        ..fail(LyricsHttpFailure.unreachable);
      await viewModel().findOnline();
      expect(shown(), 'notSearched');
      expect(fakes.http.requests, hasLength(1));
    });
  });

  test('a lookup shows "searching" while it runs', () async {
    await start(isOnlineOn: true);
    await view();
    fakes.http.answer(200, lrclibAnswer(synced: madeUpLrc));
    final lookup = viewModel().findOnline();
    expect(
      container.read(lyricsViewProvider(songId)).value,
      const LyricsMissing(OnlineLookup.searching),
    );
    await lookup;
    expect(await view(), isA<LyricsShown>());
  });

  group('estimatedPositionMs', () {
    test('moves on at the playback speed while playing', () {
      expect(
        estimatedPositionMs(
          positionMs: 10000,
          isPlaying: true,
          sinceUpdate: const Duration(milliseconds: 200),
          speed: 1.5,
        ),
        10300,
      );
    });

    test('stays put while paused', () {
      expect(
        estimatedPositionMs(
          positionMs: 10000,
          isPlaying: false,
          sinceUpdate: const Duration(seconds: 2),
        ),
        10000,
      );
    });

    test('never runs ahead more than the lead, nor past the song', () {
      expect(
        estimatedPositionMs(
          positionMs: 10000,
          isPlaying: true,
          sinceUpdate: const Duration(seconds: 5),
        ),
        10000 + maxPositionLead.inMilliseconds,
      );
      expect(
        estimatedPositionMs(
          positionMs: 10000,
          isPlaying: true,
          sinceUpdate: const Duration(milliseconds: 500),
          durationMs: 10200,
        ),
        10200,
      );
    });
  });
}
