import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/app.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/favourites_repository.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/data/repositories/play_history_repository.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/features/home/home_page.dart';
import 'package:music_player/features/player_bar/player_controller.dart';
import 'package:music_player/features/settings/app_settings_view_model.dart';

import '../../core/ui_test_kit.dart';
import '../../data/chords/library_progressions_kit.dart';
import '../../data/test_kit.dart';
import '../../features/library_scan/scan_test_kit.dart';
import '../app_test_kit.dart';
import 'layout_faults.dart';

/// Shared by the layout tests: the whole app on a narrow phone, in the languages with the longest
/// words (German, Russian, French), and in Hindi, Japanese and English.

const Size narrowPhone = Size(360, 780);

const List<String> layoutLanguages = ['en', 'de', 'ru', 'fr', 'hi', 'ja'];

const List<double> layoutTextScales = [1, largeTextScale];

const int _songCount = 14;

const int _mostWaits = 20;

/// Styles, languages and moods of the made-up songs, in turn.
const List<({String style, String language, double happy, double bpm})> _songKinds = [
  (style: 'Pop---K-pop', language: 'ko', happy: 0.9, bpm: 128),
  (style: 'Rock---Shoegaze', language: 'ja', happy: 0.2, bpm: 96),
  (style: 'Electronic---Drum n Bass', language: 'en', happy: 0.6, bpm: 172),
  (style: 'Jazz---Fusion', language: 'pt', happy: 0.5, bpm: 110),
];

/// The whole app on a narrow phone, with songs that have tags, chords, plays, hearts and
/// playlists. The first song plays, so the mini player shows. [seedMore] adds to the database
/// before the app starts. So few songs make mixes only with a [tuning] of few mixes.
Future<TestApp> pumpLayoutApp(
  WidgetTester tester, {
  Future<void> Function(AppDatabase db, List<int> songIds)? seedMore,
  Tuning tuning = const Tuning(),
}) async {
  // What an earlier test loaded answers only in that test's own time.
  rootBundle.clear();
  final app = TestApp(
    isOnboardingFinished: true,
    moreSongs: [for (var id = 3; id <= _songCount; id++) songRecord(id, albumId: id)],
    knownProgressions: realKnownProgressions,
    tuning: tuning,
  );
  final ids = (await tester.runAsync(() async {
    final ids = await _seedLibrary(app.db);
    await seedMore?.call(app.db, ids);
    return ids;
  }))!;
  await app.start(tester, size: narrowPhone);
  await settleLayout(tester);
  // Not awaited: it waits for frames.
  unawaited(
    containerOf(
      tester,
    ).read(playerControllerProvider.notifier).playSongs(ids, listName: 'Made-up list'),
  );
  await settleLayout(tester);
  return app;
}

/// The app on a phone without any song.
Future<TestApp> pumpEmptyLayoutApp(WidgetTester tester) async {
  // What an earlier test loaded answers only in that test's own time.
  rootBundle.clear();
  final app = TestApp(isOnboardingFinished: true, hasSongs: false);
  await app.start(tester, size: narrowPhone);
  await settleLayout(tester);
  return app;
}

/// Before the app starts: later, its open lists hold the database until the next frame. The first
/// scan finds these same files.
Future<List<int>> _seedLibrary(AppDatabase db) async {
  await LibraryRepository(
    db,
    DateTime.now,
  ).setPickedFolders([const PickedFolder(path: musicRoot, relativePath: 'Music/')]);
  final ids = await seedSongs(db, [
    for (var id = 1; id <= _songCount; id++)
      scannedSong(id, relativePath: 'Music/', fileName: 'Song $id.mp3', title: 'Made-up song $id'),
  ]);
  for (final (index, id) in ids.indexed) {
    final kind = _songKinds[index % _songKinds.length];
    await seedAnalysis(
      db,
      id,
      embedding: axisEmbedding(index % _songKinds.length, Random(index)),
      styles: [(kind.style, 0.8), ('Pop---Ballad', 0.4)],
      languageCode: kind.language,
      moodHappy: kind.happy,
      bpm: kind.bpm,
      loudnessLufs: -9,
      source: AnalysisSource.phone,
    );
    await seedChords(db, id, 'C G Am F C G Am F Dm G C Am');
    await PlayHistoryRepository(
      db,
      DateTime.now,
      const Tuning().plays,
    ).recordPlay(songId: id, playedMs: 170000, outcome: PlayOutcome.completed);
  }
  for (final id in ids.take(5)) {
    await FavouritesRepository(db, DateTime.now).addFavourite(id);
  }
  await PlaylistRepository(db, DateTime.now).createWithSongs('Made-up list', ids);
  return ids;
}

/// The context of Home's navigator, to open pages and sheets with.
BuildContext layoutContext(WidgetTester tester) => tester.element(find.byType(HomePage));

/// Runs [open], which opens a page or a sheet, and shows it.
Future<void> openLayout(WidgetTester tester, void Function(BuildContext context) open) async {
  open(layoutContext(tester));
  await settleLayout(tester);
}

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MusicPlayerApp)));

/// Fails with a list of all faults of [page] ([layoutFaultsOf]).
Future<void> expectLayoutHolds(
  WidgetTester tester,
  String page, {
  Future<void> Function()? before,
}) async => expectNoLayoutFaults(await layoutFaultsOf(tester, page, before: before));

void expectNoLayoutFaults(Set<String> faults) => expect(faults, isEmpty, reason: faults.join('\n'));

/// Scrolls [page] through in every language and text size, and gives all its faults. For a test
/// that shows several pages in turn: a fault on the first must not hide those of the next.
/// [before] runs after each change of language or size.
Future<Set<String>> layoutFaultsOf(
  WidgetTester tester,
  String page, {
  Future<void> Function()? before,
}) async {
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final settings = containerOf(tester).read(appSettingsProvider.notifier);
  final faults = <String>{};
  for (final textScale in layoutTextScales) {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    for (final language in layoutLanguages) {
      await tester.runAsync(() => settings.setAppLanguage(language));
      await _pumpFrames(tester);
      await before?.call();
      // Search loads anew in every language. Grey bars instead of words would hide every fault.
      for (var i = 0; i < _mostWaits && find.byType(ListSkeleton).evaluate().isNotEmpty; i++) {
        await settleLayout(tester);
      }
      expect(find.byType(ListSkeleton), findsNothing, reason: '$page $language still loads');
      final name = '$page $language ${(textScale * 100).round()}%';
      for (final fault in await _faultsWhileScrolling(tester, name)) {
        faults.add('$name $fault');
      }
    }
  }
  // An overflow also throws; the list below says more.
  Object? error = tester.takeException();
  while (error != null) {
    if (!'$error'.contains('overflowed') && !'$error'.contains('Multiple exceptions')) {
      faults.add('error on $page: $error');
    }
    error = tester.takeException();
  }
  return faults;
}

/// [layoutFaultsOf] for a menu that [open] opens: it keeps the words of the language it was opened
/// in, so it is opened again in every language. Closes it at the end.
Future<Set<String>> menuFaultsOf(
  WidgetTester tester,
  String page,
  Future<void> Function() open,
) async {
  var isOpen = false;
  Future<void> close() async {
    if (isOpen) await tester.binding.handlePopRoute();
    await settleLayout(tester);
  }

  final faults = await layoutFaultsOf(
    tester,
    page,
    before: () async {
      await close();
      await open();
      isOpen = true;
      await settleLayout(tester);
    },
  );
  await close();
  return faults;
}

/// Lets the database answer in real time, then shows it. Never "until nothing moves": the playing
/// song's bars always do.
Future<void> settleLayout(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Future<void> tapLayout(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await settleLayout(tester);
}

Future<void> _pumpFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

/// The faults on screen, from the top of the front list to its end.
Future<Set<String>> _faultsWhileScrolling(WidgetTester tester, String name) async {
  final faults = layoutFaults(tester);
  await takeLayoutPicture(tester, '$name 0');
  final position = _frontList(tester);
  if (position == null) return faults;
  position.jumpTo(0);
  await tester.pump();
  for (var step = 1; position.pixels < position.maxScrollExtent - 1; step++) {
    position.jumpTo(
      (position.pixels + position.viewportDimension * 0.8).clamp(0, position.maxScrollExtent),
    );
    await tester.pump();
    faults.addAll(layoutFaults(tester));
    await takeLayoutPicture(tester, '$name $step');
  }
  position.jumpTo(0);
  await tester.pump();
  return faults;
}

/// The list in front that scrolls up and down, if any.
ScrollPosition? _frontList(WidgetTester tester) {
  final lists = tester
      .stateList<ScrollableState>(find.byType(Scrollable).hitTestable())
      .where((list) => list.position.axis == Axis.vertical && list.position.maxScrollExtent > 0);
  return lists.lastOrNull?.position;
}
