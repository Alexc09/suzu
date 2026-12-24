import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/widgets/glass_top_buttons.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/features/music_map/map_kind_names.dart';
import 'package:music_player/features/music_map/music_map_host.dart';
import 'package:music_player/features/music_map/music_map_provider.dart';
import 'package:music_player/features/music_map/draw/walk_drawing_touch.dart';
import 'package:music_player/features/music_map/page/map_cards.dart';
import 'package:music_player/features/music_map/page/map_stage.dart';
import 'package:music_player/features/music_map/page/music_map_page.dart';
import 'package:music_player/features/music_map/page/town_view.dart';
import 'package:music_player/features/music_map/town/town_signs.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../../data/music_map/map_test_kit.dart';
import '../../../core/ui_test_kit.dart';
import '../../analysis_fakes.dart';
import '../town/town_test_kit.dart';

/// Give a folder to look at the pictures: `--dart-define=MAP_PICTURES=<folder>`.
const _pictureFolder = String.fromEnvironment('MAP_PICTURES');

final _l10n = AppLocalizationsEn();

MusicMap _map(List<int> counts, {int notYet = 0}) => MusicMap(
  songIdsByKind: mapWith(counts).songIdsByKind,
  notYetSongIds: [for (var i = 0; i < notYet; i++) 100000 + i],
  mixSongIds: const [],
);

class _FakeHost implements MusicMapHost {
  int turnOns = 0;

  @override
  Future<void> turnOnAnalysis() async => turnOns++;

  @override
  void noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The mini player and the tabs under a page of the shell.
const _shellBars = 140.0;
const _statusBar = 24.0;

void main() {
  setUpAll(loadAppFonts);

  Future<void> pumpPage(
    WidgetTester tester, {
    FutureOr<MusicMap?> Function()? load,
    Size size = const Size(411, 800),
    double bottomBars = _shellBars,
    double textScale = 1,
    Brightness brightness = Brightness.light,
    bool isAiEnabled = true,
    VoidCallback? onChooseFromList,
    VoidCallback? onShowList,
    List<Override> overrides = const [],
  }) async {
    const pixelRatio = 3.0;
    usePhoneWindow(tester, size: size, pixelRatio: pixelRatio);
    tester.view.padding = FakeViewPadding(
      top: _statusBar * pixelRatio,
      bottom: bottomBars * pixelRatio,
    );
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          aiEnabledProvider.overrideWithValue(isAiEnabled),
          musicMapProvider.overrideWith((ref) => (load ?? () => _map(madeUpCounts))()),
          ...overrides,
        ],
        child: RepaintBoundary(
          child: themedApp(
            MusicMapPage(onChooseFromList: onChooseFromList, onShowList: onShowList),
            textScale: textScale,
            brightness: brightness,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> savePicture(WidgetTester tester, String name) async {
    if (_pictureFolder.isEmpty) return;
    final page = tester.renderObject<RenderRepaintBoundary>(
      find.ancestor(of: find.byType(MaterialApp), matching: find.byType(RepaintBoundary)).first,
    );
    await tester.runAsync(() async {
      final image = await page.toImage(pixelRatio: 3);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$_pictureFolder/$name.png')
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  Iterable<SemanticsNode> spoken(WidgetTester tester) =>
      tester.semantics.simulatedAccessibilityTraversal();

  group('states', () {
    testWidgets('loading: grey rows, no list button', (tester) async {
      await pumpPage(tester, load: () => Completer<MusicMap?>().future, onShowList: () {});
      expect(find.text(_l10n.mapTitle), findsOneWidget);
      expect(find.byType(ListSkeleton), findsOneWidget);
      expect(find.byTooltip(_l10n.mapShowAsList), findsNothing);
    });

    testWidgets('an error, then loading again after "Try again"', (tester) async {
      var loads = 0;
      final second = Completer<MusicMap?>();
      await pumpPage(tester, load: () => loads++ == 0 ? throw StateError('broken') : second.future);
      expect(find.text(_l10n.libraryLoadError), findsOneWidget);
      await tester.tap(find.text(_l10n.libraryTryAgain));
      await tester.pump();
      expect(find.byType(ListSkeleton), findsOneWidget);
      second.complete(_map(madeUpCounts));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(MapStage), findsOneWidget);
    });

    testWidgets('AI off: why, and the button that turns the analysis on', (tester) async {
      final host = _FakeHost();
      await pumpPage(
        tester,
        isAiEnabled: false,
        load: () => null,
        overrides: [musicMapHostProvider.overrideWithValue(host)],
      );
      expect(find.text(_l10n.mapAiOffTitle), findsOneWidget);
      expect(find.text(_l10n.mapAiOffText), findsOneWidget);
      await savePicture(tester, 'page-ai-off');
      await tester.tap(find.text(_l10n.mapAiOffButton));
      expect(host.turnOns, 1);
    });

    testWidgets('AI on and the map still null: loading, not "AI off"', (tester) async {
      await pumpPage(tester, load: () => null);
      expect(find.byType(ListSkeleton), findsOneWidget);
      expect(find.text(_l10n.mapAiOffTitle), findsNothing);
    });

    const progresses = {
      AnalysisActivity.running: '3 of 646 songs analysed',
      AnalysisActivity.waitingForCharging: 'Paused · waiting for charging',
      AnalysisActivity.notRunning: null,
      AnalysisActivity.done: null,
    };
    for (final MapEntry(key: activity, value: status) in progresses.entries) {
      testWidgets('nothing analysed, ${activity.name}', (tester) async {
        final progress = AnalysisProgress(activity: activity, analysedCount: 3, songCount: 646);
        await pumpPage(
          tester,
          load: () => _map(const [], notYet: 646),
          onShowList: () {},
          overrides: [analysisProgressProvider.overrideWith((ref) => Stream.value(progress))],
        );
        expect(find.text(_l10n.mapEmptyTitle), findsOneWidget);
        expect(
          find.text(status == null ? _l10n.mapEmptyText : '$status. ${_l10n.mapEmptyText}'),
          findsOneWidget,
        );
        expect(find.byType(MapStage), findsNothing);
        expect(find.byTooltip(_l10n.mapShowAsList), findsNothing);
        expect(
          find.text(_l10n.analysisStartNow),
          activity == AnalysisActivity.notRunning ? findsOneWidget : findsNothing,
        );
        if (activity == AnalysisActivity.running) await savePicture(tester, 'page-nothing-yet');
      });
    }

    for (final (name, isPaused, call) in [
      ('"Not now" at setup', false, 'startWithoutCharging'),
      ('paused in Settings', true, 'resume'),
    ]) {
      testWidgets('nothing analysed, $name: the page starts it', (tester) async {
        final analysis = FakeAnalysis(notRunningProgress(0, 646, isPausedByUser: isPaused));
        await pumpPage(
          tester,
          load: () => _map(const [], notYet: 646),
          overrides: [
            analysisProgressSourceProvider.overrideWithValue(analysis),
            analysisControlsProvider.overrideWithValue(analysis),
            libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
          ],
        );
        await tester.pump();
        await savePicture(tester, 'page-start-now');
        await tester.tap(find.text(_l10n.analysisStartNow));
        await tester.pump(const Duration(seconds: 1));
        expect(analysis.calls, [call]);
        expect(find.text(_l10n.settingsAnalysisStarted), isPaused ? findsNothing : findsOneWidget);

        analysis.progress = runningProgress(0, 646);
        await tester.pump();
        await tester.pump();
        expect(find.text(_l10n.analysisStartNow), findsNothing);
      });
    }

    testWidgets('only long mixes and failed songs: why, and the way to the list', (tester) async {
      var isListShown = false;
      for (final map in const [
        MusicMap(songIdsByKind: {}, notYetSongIds: [], mixSongIds: [1, 2]),
        MusicMap(songIdsByKind: {}, notYetSongIds: [], failedSongIds: [3], mixSongIds: []),
      ]) {
        isListShown = false;
        await tester.pumpWidget(const SizedBox());
        await pumpPage(tester, load: () => map, onShowList: () => isListShown = true);
        expect(find.text(_l10n.mapNoSongsTitle), findsOneWidget);
        expect(find.text(_l10n.mapNoSongsText), findsOneWidget);
        expect(find.text(_l10n.mapEmptyTitle), findsNothing);
        await tester.tap(
          find.descendant(
            of: find.byType(GlassTopButtons),
            matching: find.byTooltip(_l10n.mapShowAsList),
          ),
        );
        expect(isListShown, isTrue);
        expect(find.text(_l10n.mapShowAsList), findsNothing, reason: 'only in the top bar');
      }
      // One song that waits: the map does start once it is analysed.
      await tester.pumpWidget(const SizedBox());
      const waiting = MusicMap(songIdsByKind: {}, notYetSongIds: [4], mixSongIds: [1]);
      await pumpPage(tester, load: () => waiting, onShowList: () {});
      expect(find.text(_l10n.mapEmptyTitle), findsOneWidget);
    });

    testWidgets('some analysed: the note; all analysed: none', (tester) async {
      await pumpPage(tester, load: () => _map(const [60, 40], notYet: 423));
      expect(find.textContaining(_l10n.mapSoFar(100, 523)).hitTestable(), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await pumpPage(tester);
      expect(find.byType(MapNote), findsNothing);
    });

    for (final (name, size) in [
      ('200%', const Size(360, 640)),
      ('sideways', const Size(800, 360)),
    ]) {
      testWidgets('without a map, $name: each state scrolls and its button is above the bars', (
        tester,
      ) async {
        final host = _FakeHost();
        await pumpPage(
          tester,
          size: size,
          textScale: 2,
          isAiEnabled: false,
          load: () => null,
          overrides: [musicMapHostProvider.overrideWithValue(host)],
        );
        await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -2000));
        await tester.pump(const Duration(seconds: 1));
        final button = tester.getRect(find.byType(PillButton));
        expect(button.bottom, lessThanOrEqualTo(size.height - _shellBars));
        final label = tester.renderObject<RenderParagraph>(find.text(_l10n.mapAiOffButton));
        expect(label.didExceedMaxLines, isFalse);
        await tester.pumpWidget(const SizedBox());
        await pumpPage(tester, size: size, textScale: 2, load: () => Completer<MusicMap?>().future);
      });
    }
  });

  group('buttons', () {
    testWidgets('both ways to a list show only when they lead somewhere', (tester) async {
      await pumpPage(tester);
      expect(find.byTooltip(_l10n.mapShowAsList), findsNothing);
      expect(find.text(_l10n.mapDrawChooseFromList), findsNothing);
      await tester.pumpWidget(const SizedBox());

      final taps = <String>[];
      await pumpPage(
        tester,
        onChooseFromList: () => taps.add('walk'),
        onShowList: () => taps.add('list'),
      );
      await tester.tap(find.byTooltip(_l10n.mapShowAsList));
      await tester.tap(find.text(_l10n.mapWalkButton));
      await tester.pump();
      await tester.tap(find.text(_l10n.mapDrawChooseFromList));
      expect(taps, ['list', 'walk']);
    });
  });

  group('screen readers', () {
    testWidgets('title, note, town, neighbourhoods by size, hint', (tester) async {
      final handle = tester.ensureSemantics();
      final map = _map(madeUpCounts, notYet: 423);
      await pumpPage(tester, load: () => map);

      const kinds = [
        MapKind('Latin'),
        MapKind('Classical'),
        MapKind('Pop'),
        MapKind('Electronic'),
        MapKind('Stage & Screen'),
        MapKind('Jazz'),
        MapKind('Folk, World, & Country'),
        MapKind('Rock'),
        MapKind('Blues'),
      ];
      String button(MapKind kind) =>
          _l10n.mapVisitLabel(mapKindName(_l10n, kind), _l10n.mapSongs(map.songIdsOf(kind).length));
      expect(
        [
          for (final node in spoken(tester))
            if (node.label.isNotEmpty) node.label,
        ],
        [
          _l10n.back,
          _l10n.mapTitle,
          '${_l10n.mapSoFar(599, 1022)} ${_l10n.mapOthersJoin}',
          _l10n.mapTownLabel(_l10n.mapSongs(599)),
          ...kinds.map(button),
          _l10n.mapTapHint,
          _l10n.mapWalkButton,
        ],
      );
      for (final kind in kinds) {
        final node = find.semantics.byLabel(button(kind));
        expect(node, isSemantics(isButton: true, hasTapAction: true));
      }
      handle.dispose();
    });

    testWidgets('the town sends to the list only when its button is there', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpPage(tester, onShowList: () {});
      expect(
        find.semantics.byLabel(_l10n.mapTownLabelWithList(_l10n.mapSongs(599))),
        findsOneWidget,
      );
      expect(find.semantics.byLabel(_l10n.mapShowAsList), findsOneWidget);
      handle.dispose();
    });
  });

  group('room', () {
    for (final (name, size, scale) in [
      ('360x640-200', const Size(360, 640), 2.0),
      ('800x360-100', const Size(800, 360), 1.0),
      ('800x360-200', const Size(800, 360), 2.0),
    ]) {
      testWidgets('$name: nothing covers the town, and all of it can be reached', (tester) async {
        await pumpPage(
          tester,
          size: size,
          textScale: scale,
          load: () => _map(madeUpCounts, notYet: 423),
          onChooseFromList: () {},
        );
        await savePicture(tester, 'page-$name');
        final town = tester.getRect(find.byType(TownView));
        expect(town.height, greaterThanOrEqualTo(scale == 1 ? 280 : 400));
        for (final card in [find.byType(MapNote), find.byType(MapTownBar)]) {
          expect(tester.getRect(card).overlaps(town), isFalse, reason: '$card');
        }
        final signs = tester
            .widgetList<CustomPaint>(find.byType(CustomPaint))
            .map((paint) => paint.painter)
            .whereType<TownSignsPainter>()
            .single
            .signs;
        expect(signs, hasLength(nineGenres.length));
        for (final sign in signs) {
          expect(sign.board.top, greaterThanOrEqualTo(0));
          expect(sign.board.bottom, lessThanOrEqualTo(town.height + 0.01), reason: '${sign.kind}');
        }
        await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -3000));
        await tester.pump(const Duration(seconds: 1));
        await savePicture(tester, 'page-$name-scrolled');
        expect(
          tester.getRect(find.byType(MapTownBar)).bottom,
          lessThanOrEqualTo(size.height - _shellBars),
        );
        expect(
          tester.getRect(find.byType(TownView)).bottom,
          lessThanOrEqualTo(size.height - _shellBars),
        );
        final label = tester.renderObject<RenderParagraph>(find.text(_l10n.mapWalkButton));
        expect(label.didExceedMaxLines, isFalse);
        await tester.ensureVisible(find.text(_l10n.mapWalkButton));
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.text(_l10n.mapWalkButton));
        await tester.pump();
        expect(find.byType(WalkDrawingTouch), findsOneWidget);
      });
    }

    for (final brightness in Brightness.values) {
      testWidgets('411x800 ${brightness.name}: no scrolling', (tester) async {
        await pumpPage(tester, load: () => _map(madeUpCounts, notYet: 423), brightness: brightness);
        await tester.pump(const Duration(milliseconds: 4300));
        final position = tester.state<ScrollableState>(find.byType(Scrollable)).position;
        expect(position.maxScrollExtent, 0);
        await savePicture(tester, 'page-${brightness.name}');
      });
    }
  });
}
