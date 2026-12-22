import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/rescan_on_resume.dart';
import 'package:music_player/core/clock.dart' as core;
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/play_history_repository.dart';
import 'package:music_player/features/home/home_host.dart';
import 'package:music_player/features/home/home_page.dart';
import 'package:music_player/features/home/home_state.dart';
import 'package:music_player/features/home/home_view_model.dart';
import 'package:music_player/features/library_scan/library_scan_state.dart';
import 'package:music_player/features/library_scan/library_scan_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../core/ui_test_kit.dart';
import '../data/test_kit.dart';
import '../features/home/home_test_kit.dart';

/// The scan at the return finds the same files, so it changes nothing.
class _NothingNew extends LibraryScanViewModel {
  @override
  LibraryScanState build() => const LibraryScanIdle();

  @override
  Future<void> scan() async {}
}

/// Home's own view model, counting its loads.
class _CountedHome extends HomeViewModel {
  int loadCount = 0;

  @override
  Future<HomeState> build() {
    loadCount++;
    return super.build();
  }
}

class _MovingClock implements core.Clock {
  _MovingClock(this._clock);

  final FixedClock _clock;

  @override
  DateTime now() => _clock.now;
}

/// Home when the app comes back to the front later.
void main() {
  late AppDatabase db;
  late FixedClock clock;
  late _CountedHome home;
  late ScrollController scroll;

  setUpAll(loadAppFonts);
  setUp(() => db = inMemoryDatabase());

  Future<void> settle(WidgetTester tester, {void Function()? onFrame}) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 50));
      onFrame?.call();
    }
  }

  Future<ProviderContainer> openHome(WidgetTester tester, DateTime at) async {
    // Lower than Home, so it scrolls.
    usePhoneWindow(tester, size: Size(phoneSize.width, phoneSize.height / 2));
    clock = FixedClock(at);
    home = _CountedHome();
    scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.runAsync(() async {
      final ids = await seedSongs(db, [
        for (var i = 1; i <= 4; i++) scannedSong(i, title: 'Harbour Lights $i'),
      ]);
      await PlayHistoryRepository(db, clock.asClock, const PlayTuning()).recordPlay(
        songId: ids.first,
        playedMs: 60000,
        outcome: PlayOutcome.completed,
        startedAt: at.subtract(const Duration(hours: 1)),
      );
    });
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(clock.asClock),
        core.clockProvider.overrideWithValue(_MovingClock(clock)),
        libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
        playerServiceProvider.overrideWithValue(FakePlayerService()),
        homeHostProvider.overrideWithValue(FakeHomeHost()),
        aiEnabledProvider.overrideWithValue(false),
        libraryScanProvider.overrideWith(_NothingNew.new),
        homeViewModelProvider.overrideWith(() => home),
      ],
    );
    container.read(rescanOnResumeProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: themedApp(HomePage(scrollController: scroll), disableAnimations: true),
      ),
    );
    await settle(tester);
    return container;
  }

  Future<void> close(WidgetTester tester, ProviderContainer container) async {
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    await tester.runAsync(db.close);
    await tester.pump(const Duration(seconds: 1));
  }

  void comeBack(WidgetTester tester) {
    for (final state in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  }

  testWidgets('the next morning Home loads again, in place', (tester) async {
    final container = await openHome(tester, DateTime(2026, 3, 30, 20));
    HomeState shown() => container.read(homeViewModelProvider).requireValue;
    expect(shown().partOfDay, PartOfDay.evening);
    scroll.jumpTo(100);
    await tester.pump();

    clock.now = DateTime(2026, 3, 31, 8);
    final loadsBefore = home.loadCount;
    comeBack(tester);
    await settle(
      tester,
      onFrame: () {
        expect(find.byType(ListSkeleton), findsNothing);
        expect(container.read(homeViewModelProvider).hasValue, isTrue);
        expect(scroll.offset, 100);
      },
    );
    expect(home.loadCount, loadsBefore + 1);
    expect(shown().partOfDay, PartOfDay.morning);
    await close(tester, container);
  });

  testWidgets('back in the same part of the day, Home does not load again', (tester) async {
    final container = await openHome(tester, DateTime(2026, 3, 31, 18, 5));
    final loadsBefore = home.loadCount;
    clock.now = DateTime(2026, 3, 31, 21, 55);
    comeBack(tester);
    await settle(tester);
    expect(home.loadCount, loadsBefore);
    await close(tester, container);
  });

  test('another day, part of the day or late night is out of date', () {
    HomeState loadedAt(DateTime time, {bool hasMusicAccess = true}) => HomeState(
      hasMusicAccess: hasMusicAccess,
      songCount: 1,
      analysedSongCount: 0,
      recentlyPlayed: const [],
      favourites: const [],
      favouriteCount: 0,
      mostPlayed: const [],
      hasHistory: false,
      loadedAt: time,
    );
    const mixes = MixTuning(lateNightStartHour: 22, lateNightEndHour: 6);
    bool isOld(DateTime then, DateTime now) =>
        isHomeOutOfDate(loadedAt(then), now: now, mixes: mixes);
    final noon = DateTime(2026, 3, 31, 12);
    expect(isOld(noon, DateTime(2026, 3, 31, 17, 59)), isFalse);
    expect(isOld(noon, DateTime(2026, 3, 31, 18)), isTrue);
    expect(isOld(noon, DateTime(2026, 4, 1, 12)), isTrue);
    expect(isOld(DateTime(2026, 3, 31, 21), DateTime(2026, 3, 31, 22)), isTrue);
    expect(isOld(DateTime(2026, 3, 31, 5), DateTime(2026, 3, 31, 6)), isTrue);
    expect(isHomeOutOfDate(loadedAt(noon, hasMusicAccess: false), now: noon, mixes: mixes), isTrue);
  });
}
