import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/features/music_map/map_kind_names.dart';
import 'package:music_player/features/music_map/page/map_cards.dart';
import 'package:music_player/features/music_map/page/map_clock.dart';
import 'package:music_player/features/music_map/page/map_stage.dart';
import 'package:music_player/features/music_map/page/town_view.dart';
import 'package:music_player/features/music_map/town/town_life_painter.dart';
import 'package:music_player/features/music_map/town/town_painter.dart';
import 'package:music_player/features/music_map/town/town_signs.dart';

import '../../../data/music_map/map_test_kit.dart';
import '../../../core/ui_test_kit.dart';
import '../town/town_test_kit.dart';

/// Give a folder to look at the pictures: `--dart-define=MAP_PICTURES=<folder>`.
const _pictureFolder = String.fromEnvironment('MAP_PICTURES');

MusicMap _map(List<int> counts, {int notYet = 0}) => MusicMap(
  songIdsByKind: mapWith(counts).songIdsByKind,
  notYetSongIds: [for (var i = 0; i < notYet; i++) 100000 + i],
  mixSongIds: const [],
);

Finder _painted<T extends CustomPainter>() =>
    find.byWidgetPredicate((w) => w is CustomPaint && w.painter is T);

T _painter<T extends CustomPainter>(WidgetTester tester) =>
    tester.widget<CustomPaint>(_painted<T>()).painter! as T;

void main() {
  setUpAll(loadAppFonts);

  Future<void> pumpStage(
    WidgetTester tester,
    MusicMap map, {
    bool hasListButton = false,
    double textScale = 1,
    bool disableAnimations = false,
    Brightness brightness = Brightness.light,
  }) => tester.pumpWidget(
    themedApp(
      RepaintBoundary(
        child: ProviderScope(
          child: MapStage(map: map, onChooseFromList: null, hasListButton: hasListButton),
        ),
      ),
      textScale: textScale,
      disableAnimations: disableAnimations,
      brightness: brightness,
    ),
  );

  testWidgets('a tap in each neighbourhood and on each sign visits that kind; grass does nothing', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final visited = <MapKind>[];
    await tester.pumpWidget(
      ProviderScope(
        child: themedApp(
          SizedBox(
            height: 500,
            child: TownView(
              map: _map(madeUpCounts),
              label: 'the town',
              time: null,
              onVisit: visited.add,
            ),
          ),
        ),
      ),
    );
    final townAt = tester.getTopLeft(find.byType(TownView));
    final scene = _painter<TownPainter>(tester).scene;
    final signs = _painter<TownSignsPainter>(tester).signs;
    expect(signs, hasLength(nineGenres.length));
    for (final n in scene.neighbourhoods) {
      visited.clear();
      // The upper half of the patch, clear of the signs.
      await tester.tapAt(townAt + n.place.centre - Offset(0, n.place.radiusY * 0.6));
      expect(visited, [n.kind]);
    }
    var besideItsPatch = 0;
    for (final sign in signs) {
      for (final point in [
        sign.board.topLeft + const Offset(2, 2),
        sign.board.topRight + const Offset(-2, 2),
        sign.board.bottomCenter - const Offset(0, 2),
      ]) {
        visited.clear();
        await tester.tapAt(townAt + point);
        expect(visited, [sign.kind], reason: '$point');
        if (scene.kindAt(point) != sign.kind) besideItsPatch++;
      }
    }
    expect(besideItsPatch, isPositive, reason: 'every point was on its own patch: says nothing');

    visited.clear();
    final grass = [
      for (var x = 4.0; x < 400; x += 8)
        for (var y = 4.0; y < 400; y += 8) Offset(x, y),
    ].firstWhere((p) => scene.kindAt(p) == null && !signs.any((s) => s.board.contains(p)));
    await tester.tapAt(townAt + grass);
    expect(visited, isEmpty);
  });

  testWidgets('with 1 or 2 songs a sign is one low line that is as easy to tap, until the third', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    usePhoneWindow(tester);
    final visited = <MapKind>[];
    Future<List<TownSign>> show(List<int> counts) async {
      await tester.pumpWidget(
        ProviderScope(
          child: themedApp(
            SizedBox(
              height: 500,
              child: TownView(
                map: _map(counts),
                label: 'the town',
                time: null,
                onVisit: visited.add,
              ),
            ),
          ),
        ),
      );
      return _painter<TownSignsPainter>(tester).signs;
    }

    TownSign of(List<TownSign> signs, int place) =>
        signs.singleWhere((sign) => sign.kind == nineGenres[place]);
    final signs = await show(const [60, 2, 1, 3]);
    final names = [for (final kind in nineGenres) mapKindName(AppLocalizationsEn(), kind)];
    expect(of(signs, 1).firstLine, '${names[1]} 2');
    expect(of(signs, 2).firstLine, '${names[2]} 1');
    expect(of(signs, 3).firstLine, names[3], reason: 'two lines');
    expect(of(signs, 1).board.height, lessThan(of(signs, 3).board.height / 1.5));
    expect(find.bySemanticsLabel('${names[1]}, 2 songs. Visit it'), findsOneWidget);

    final small = of(signs, 1);
    expect(small.touchArea.height, 48);
    final townAt = tester.getTopLeft(find.byType(TownView));
    for (final y in [small.touchArea.top + 1, small.touchArea.bottom - 1]) {
      visited.clear();
      await tester.tapAt(townAt + Offset(small.board.center.dx, y));
      expect(visited, [small.kind]);
    }

    final grown = of(await show(const [60, 3, 1, 3]), 1);
    expect(grown.firstLine, names[1]);
    expect(
      grown.board.height,
      greaterThan(small.board.height * 1.5),
      reason: 'room for both lines',
    );
    semantics.dispose();
  });

  testWidgets('counts that change do not move the town, but the signs count on', (tester) async {
    usePhoneWindow(tester);
    await pumpStage(tester, _map(const [60, 39], notYet: 400));
    final scene = _painter<TownPainter>(tester).scene;
    final signs = _painter<TownSignsPainter>(tester).signs;
    final box = tester.getRect(find.byType(TownView));
    await pumpStage(tester, _map(const [60, 40], notYet: 399));
    expect(_painter<TownPainter>(tester).scene, same(scene));
    expect(_painter<TownSignsPainter>(tester).signs, isNot(same(signs)));
    expect(find.textContaining('100 of 499 songs'), findsOneWidget);

    // The last song joined: the note goes, its room stays.
    await pumpStage(tester, _map(const [60, 439]));
    expect(find.byType(MapNote).hitTestable(), findsNothing);
    expect(tester.getRect(find.byType(TownView)), box);
    expect(_painter<TownPainter>(tester).scene, same(scene));

    // Another neighbourhood needs a place of its own.
    await pumpStage(tester, _map(const [60, 439, 5]));
    expect(_painter<TownPainter>(tester).scene.neighbourhoods, hasLength(3));
  });

  testWidgets('the town moves only in front, and not with Remove animations', (tester) async {
    usePhoneWindow(tester);
    await pumpStage(tester, _map(madeUpCounts));
    final ValueListenable<Duration> time = _painter<TownLifePainter>(tester).time;
    expect(_painter<BirdsPainter>(tester).time, same(time));

    Future<bool> moves() async {
      final before = time.value;
      await tester.pump(const Duration(seconds: 1));
      return time.value != before;
    }

    expect(await moves(), isTrue);

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(await moves(), isFalse, reason: 'covered');
    navigator.pop();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(await moves(), isTrue);

    const toTheBack = [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ];
    toTheBack.forEach(tester.binding.handleAppLifecycleStateChanged);
    expect(await moves(), isFalse, reason: 'in the back');
    toTheBack.reversed.skip(1).forEach(tester.binding.handleAppLifecycleStateChanged);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(await moves(), isTrue);

    await pumpStage(tester, _map(madeUpCounts), disableAnimations: true);
    expect(await moves(), isFalse, reason: 'Remove animations');
    expect(_painted<TownLifePainter>(), findsNothing);
    expect(_painted<BirdsPainter>(), findsNothing);
    expect(_painted<TownPainter>(), findsOneWidget);
  });

  testWidgets('the clock stands still when told to, and then goes on', (tester) async {
    late ValueListenable<Duration> time;
    Future<Duration> after(bool isRunning) async {
      await tester.pumpWidget(
        themedApp(
          MapClock(
            isRunning: isRunning,
            builder: (_, value) {
              time = value;
              return const SizedBox();
            },
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      return time.value;
    }

    final ran = await after(true);
    expect(ran, greaterThan(Duration.zero));
    expect(await after(false), ran);
    expect(await after(true), greaterThan(ran));
  });

  testWidgets('the walk button needs two neighbourhoods', (tester) async {
    usePhoneWindow(tester);
    final button = find.text(AppLocalizationsEn().mapWalkButton);
    await pumpStage(tester, _map(const [5]));
    expect(button, findsNothing);
    await pumpStage(tester, _map(const [5, 1]));
    expect(button, findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('fits a phone without scrolling, ${brightness.name}', (tester) async {
      usePhoneWindow(tester, size: const Size(411, 800), pixelRatio: 3);
      await pumpStage(tester, _map(madeUpCounts, notYet: 423), brightness: brightness);
      await tester.pump(const Duration(milliseconds: 4300));
      final position = tester.state<ScrollableState>(find.byType(Scrollable)).position;
      expect(position.maxScrollExtent, 0);
      final town = tester.getRect(find.byType(TownView));
      for (final card in [find.byType(MapNote), find.byType(MapTownBar)]) {
        expect(tester.getRect(card).overlaps(town), isFalse);
      }
      if (_pictureFolder.isEmpty) return;
      final stage = tester.renderObject<RenderRepaintBoundary>(
        find.ancestor(of: find.byType(MapStage), matching: find.byType(RepaintBoundary)).first,
      );
      await tester.runAsync(() async {
        final image = await stage.toImage(pixelRatio: 3);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$_pictureFolder/stage-${brightness.name}.png')
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync(png!.buffer.asUint8List());
      });
    });
  }
}
