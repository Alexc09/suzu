import 'dart:math';
import 'dart:ui' show Locale;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/logic/long_mix.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/favourites_repository.dart';
import 'package:music_player/data/repositories/labels_repository.dart';
import 'package:music_player/features/now_playing/now_playing_view_model.dart';
import 'package:music_player/features/now_playing/song_tags.dart';
import 'package:music_player/features/now_playing/song_tags_wording.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../../data/test_kit.dart';
import 'now_playing_test_kit.dart';

extension on ProviderContainer {
  /// Reads an auto-dispose provider while keeping it alive until the test ends.
  Future<T> kept<T>(ProviderListenable<Future<T>> provider) {
    final subscription = listen(provider, (_, _) {});
    addTearDown(subscription.close);
    return subscription.read();
  }
}

void main() {
  late AppDatabase db;
  late List<int> ids;
  late FakePlayerService player;
  final clock = FixedClock(DateTime(2026, 3, 1, 15));

  ProviderContainer container({Tuning tuning = const Tuning()}) {
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(clock.asClock),
        tuningProvider.overrideWithValue(tuning),
        playerServiceProvider.overrideWithValue(player),
        libraryServiceProvider.overrideWithValue(FakeLibraryService()),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  setUp(() async {
    // Song 8 (index 7) has no analysis.
    (db, ids) = await nowPlayingDatabase(analysed: const [0, 1, 2, 3, 4, 5, 6]);
    player = idlePlayer();
    addTearDown(player.dispose);
    addTearDown(db.close);
  });

  group('nowPlayingSongProvider', () {
    test(
      'a song without analysis has no tags; no music access means no artwork',
      () async {
        final details = await container().kept(
          nowPlayingSongProvider(ids[7]).future,
        );
        expect(details.song.title, 'Iron Gate');
        expect(details.tags, isNull);
        expect(details.artwork, isNull);
      },
    );

    test(
      'an analysed song has tags with the user\'s fixes and the tuned cut-offs',
      () async {
        await LabelsRepository(db, clock.asClock, const LabelTuning()).addFix(
          UserLabelFix(
            songId: ids[0],
            field: LabelField.vocals,
            action: LabelFixAction.set,
            value: VocalsValue.instrumental,
          ),
        );
        // seedAnalysis gives a 0.5 style score: sure by default, "maybe" with this tuning.
        const tuning = Tuning(songTags: SongTagTuning(styleSureFrom: 0.6));
        final tags = (await container(
          tuning: tuning,
        ).kept(nowPlayingSongProvider(ids[0]).future)).tags!;
        expect(tags.styleNames, ['K-pop']);
        expect(tags.styleConfidence, StyleConfidence.maybe);
        expect(tags.hasVocals, isFalse);
        expect(tags.language, isA<LanguageNoSinging>());

        final untuned = (await container().kept(
          nowPlayingSongProvider(ids[0]).future,
        )).tags!;
        expect(untuned.styleConfidence, StyleConfidence.sure);
      },
    );

    test('a language hidden library-wide says "Not shown" for a song in it', () async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      // The seeded songs are Korean ('ko').
      await LabelsRepository(db, clock.asClock, const LabelTuning()).addFix(
        const UserLabelFix(
          songId: null,
          field: LabelField.language,
          action: LabelFixAction.hide,
          value: 'ko',
        ),
      );

      final tags = (await container().kept(nowPlayingSongProvider(ids[0]).future)).tags!;

      expect(tags.languageValue(l10n), 'Not shown');
    });

    test('follows the user\'s fixes change after change, not only the first', () async {
      final labels = LabelsRepository(db, clock.asClock, const LabelTuning());
      final c = container();
      final provider = nowPlayingSongProvider(ids[0]);
      c.listen(provider, (_, _) {});
      Future<bool> hasVocals() async => (await c.read(provider.future)).tags!.hasVocals;
      Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 30));
      final instrumental = UserLabelFix(
        songId: ids[0],
        field: LabelField.vocals,
        action: LabelFixAction.set,
        value: VocalsValue.instrumental,
      );
      expect(await hasVocals(), isTrue);

      final firstFixId = await labels.addFix(instrumental);
      await settle();
      expect(await hasVocals(), isFalse);
      await labels.removeFix(firstFixId);
      await settle();
      expect(await hasVocals(), isTrue);
      await labels.addFix(instrumental);
      await settle();
      expect(await hasVocals(), isFalse);
    });

    test('a long mix not analysed yet already knows it is a mix, and the user\'s answer', () async {
      final mixId = (await seedSongs(db, [
        scannedSong(90, title: 'Made-up Rain Cafe Mix', durationMs: 25 * 60 * 1000),
      ])).single;
      final before = await container().kept(nowPlayingSongProvider(mixId).future);
      expect(before.tags, isNull);
      expect((before.longFile.isShown, before.longFile.isMix, before.longFile.isFixed), (
        true,
        true,
        false,
      ));

      await LabelsRepository(db, clock.asClock, const LabelTuning()).addFix(
        UserLabelFix(
          songId: mixId,
          field: LabelField.longFile,
          action: LabelFixAction.set,
          value: LongFileValue.onePiece,
        ),
      );
      final after = await container().kept(nowPlayingSongProvider(mixId).future);
      expect((after.longFile.isMix, after.longFile.isFixed), (false, true));
      // A short song shows no "Long file" row.
      final short = await container().kept(nowPlayingSongProvider(ids[7]).future);
      expect(short.longFile.isShown, isFalse);
    });

    test('a song that is not in the library is an error', () async {
      await expectLater(
        container().kept(nowPlayingSongProvider(9999).future),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('NowPlayingActions', () {
    test('repeat cycles off → all → one → off', () async {
      final actions = container().read(nowPlayingActionsProvider);
      expect(player.state.repeatMode, RepeatMode.off);
      final seen = <RepeatMode>[];
      for (var i = 0; i < 3; i++) {
        await actions.cycleRepeat();
        seen.add(player.state.repeatMode);
      }
      expect(seen, [RepeatMode.all, RepeatMode.one, RepeatMode.off]);
    });

    test('play/pause and next go to the player', () async {
      await player.setQueue([
        queueItem(ids[0]),
        queueItem(ids[1]),
      ], playWhenReady: false);
      final actions = container().read(nowPlayingActionsProvider);
      await actions.playPause();
      expect(player.state.isPlaying, isTrue);
      await actions.playPause();
      expect(player.state.isPlaying, isFalse);
      await actions.next();
      expect(player.state.currentSongId, ids[1]);
    });

    test('toggleFavourite adds, then removes, and says which', () async {
      final actions = container().read(nowPlayingActionsProvider);
      final favourites = FavouritesRepository(db, clock.asClock);
      expect(await actions.toggleFavourite(ids[2]), isTrue);
      expect(await favourites.isFavourite(ids[2]), isTrue);
      expect(await actions.toggleFavourite(ids[2]), isFalse);
      expect(await favourites.isFavourite(ids[2]), isFalse);
    });
  });

  test(
    'rating: tapping a new star sets it; tapping the same star again clears it',
    () async {
      final c = container();
      final favourites = FavouritesRepository(db, clock.asClock);
      final subscription = c.listen(songRatingProvider(ids[0]), (_, _) {});
      addTearDown(subscription.close);
      await c.read(songRatingProvider(ids[0]).future);
      final rating = c.read(songRatingProvider(ids[0]).notifier);

      await rating.tapStar(4);
      expect(c.read(songRatingProvider(ids[0])).value, 4);
      expect(await favourites.ratingFor(ids[0]), 4);

      await rating.tapStar(2);
      expect(c.read(songRatingProvider(ids[0])).value, 2);

      await rating.tapStar(2);
      expect(c.read(songRatingProvider(ids[0])).value, isNull);
      expect(await favourites.ratingFor(ids[0]), isNull);
    },
  );

  group('moreLikeThisProvider', () {
    test(
      'lists 5 other analysed songs with their closeness to the seed',
      () async {
        final rows = await container().kept(
          moreLikeThisProvider(ids[0]).future,
        );
        expect(rows, hasLength(const Tuning().moreLikeThis.sheetSongCount));
        final shownIds = [for (final row in rows) row.song.id];
        expect(shownIds, isNot(contains(ids[0])));
        expect(
          shownIds,
          isNot(contains(ids[7])),
          reason: 'song 8 has no analysis',
        );
        expect(shownIds.toSet(), hasLength(5));
        for (final row in rows) {
          final index = ids.indexOf(row.song.id);
          expect(row.song.title, madeUpTitles[index]);
          // Cosine of the angle between the two songs on the arc.
          expect(
            row.similarity,
            closeTo(cos(angleOf(index)), 1e-5),
            reason: row.song.title,
          );
        }
      },
    );

    test('a song with no analysis has nothing like it', () async {
      expect(
        await container().kept(moreLikeThisProvider(ids[7]).future),
        isEmpty,
      );
    });
  });
}
