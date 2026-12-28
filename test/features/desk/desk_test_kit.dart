import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/clock.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart' hide clockProvider;
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/desk/desk_page.dart';
import 'package:music_player/features/desk/desk_scene.dart';
import 'package:music_player/features/desk/desk_scenes_sheet.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/fake_screen_awake_service.dart';
import 'package:music_player/platform/fake_sound_levels_service.dart';
import 'package:music_player/platform/fake_system_bars_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../now_playing/now_playing_test_kit.dart';

/// Three made-up scenes, which show in words what they get.
final List<DeskScene> madeUpScenes = [
  for (final name in ['Lamp', 'Window', 'Shelf'])
    DeskScene(
      id: name.toLowerCase(),
      name: (_) => name,
      backdrop: (_) => const BoxDecoration(color: Colors.brown),
      build: (_, data) => MadeUpScene(name: name, data: data),
    ),
];

class MadeUpScene extends StatefulWidget {
  const MadeUpScene({super.key, required this.name, required this.data});

  final String name;
  final DeskSceneData data;

  @override
  State<MadeUpScene> createState() => _MadeUpSceneState();
}

class _MadeUpSceneState extends State<MadeUpScene> {
  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Text('title ${widget.data.title}'),
      Text('artist ${widget.data.artist}'),
      ValueListenableBuilder(
        valueListenable: widget.data.progress,
        builder: (_, progress, _) =>
            Text('at ${progress.position.inSeconds} of ${progress.length.inSeconds}'),
      ),
      ValueListenableBuilder(
        valueListenable: widget.data.clock,
        builder: (_, time, _) => Text('clock ${time.hour}:${time.minute}'),
      ),
    ],
  );
}

/// The desk page over a page with a button that opens it, on made-up songs.
class DeskKit {
  DeskKit(
    this.tester, {
    Map<String, Object?> saved = const {},
    InMemorySettingsStore? settings,
    DateTime? time,
  }) : settings = settings ?? InMemorySettingsStore(saved),
       clock = FixedClock(time ?? DateTime(2026, 3, 1, 15));

  final WidgetTester tester;
  final InMemorySettingsStore settings;
  final FixedClock clock;
  final FakePlayerService player = idlePlayer();
  final FakeSystemBarsService bars = FakeSystemBarsService();
  final FakeSoundLevelsService levels = FakeSoundLevelsService();
  final FakeScreenAwakeService screen = FakeScreenAwakeService();
  final GlobalKey<NavigatorState> navigator = GlobalKey();
  late AppDatabase db;
  late List<int> ids;

  /// [songCount] songs in the queue, and the page open.
  Future<void> open({
    int songCount = 3,
    bool isPlaying = false,
    bool disableAnimations = false,
    bool hasScreenReader = false,
    Size size = phoneSize,
    double textScale = 1,
    List<DeskScene>? scenes,
  }) async {
    usePhoneWindow(tester, size: size);
    if (hasScreenReader) {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        accessibleNavigation: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    }
    await seed(songCount: songCount, isPlaying: isPlaying);
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: themedApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => openDeskPage(context, scenes: scenes ?? madeUpScenes),
              child: const Text('open'),
            ),
          ),
          navigatorKey: navigator,
          disableAnimations: disableAnimations,
          textScale: textScale,
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await settle();
  }

  /// The songs and the queue, without the page.
  Future<void> seed({int songCount = 3, bool isPlaying = false}) async {
    final seeded = await tester.runAsync(() => nowPlayingDatabase(analysed: const []));
    db = seeded!.$1;
    ids = seeded.$2;
    await player.setQueue([
      for (var i = 0; i < songCount; i++) queueItem(ids[i], title: madeUpTitles[i]),
    ], playWhenReady: isPlaying);
  }

  /// After [seed].
  List<Override> get overrides => [
    databaseProvider.overrideWithValue(db),
    clockProvider.overrideWithValue(clock),
    tuningProvider.overrideWithValue(const Tuning()),
    playerServiceProvider.overrideWithValue(player),
    libraryServiceProvider.overrideWithValue(FakeLibraryService()),
    sharedSettingsStoreProvider.overrideWithValue(settings),
    soundLevelsServiceProvider.overrideWithValue(levels),
    systemBarsServiceProvider.overrideWithValue(bars),
    screenAwakeServiceProvider.overrideWithValue(screen),
  ];

  /// For the database and the page's fades: 0.5 s of the page's time.
  Future<void> settle() async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// The sheet "Scenes", by its button.
  Future<void> openSheet() async {
    await tester.tap(find.byTooltip('Choose a scene'));
    await settle();
  }

  bool get isSheetOpen => find.byType(DeskScenesSheet).evaluate().isNotEmpty;

  Future<void> close() async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(db.close);
    player.dispose();
    await tester.pump(const Duration(seconds: 5));
  }

  /// The page's own; the sheet's small pictures lie above it.
  MadeUpScene get _scene => tester.widget<MadeUpScene>(
    find.descendant(of: find.byType(DeskPage), matching: find.byType(MadeUpScene)),
  );

  DeskSceneData get data => _scene.data;

  String get sceneName => _scene.name;

  bool get isPageOpen => find.byType(DeskPage).evaluate().isNotEmpty;

  /// Whether a finger reaches the buttons.
  bool get areButtonsShown => find.byTooltip('Choose a scene').hitTestable().evaluate().isNotEmpty;

  Future<void> tapScene() async {
    await tester.tapAt(tester.getCenter(find.byType(DeskPage)) + const Offset(0, -150));
    await tester.pump();
  }

  Future<void> swipe(Offset by) async {
    await tester.dragFrom(tester.getCenter(find.byType(DeskPage)), by);
    await settle();
  }
}
