import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/map_colors.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/features/music_map/page/music_map_page.dart';
import 'package:music_player/features/music_map/page/town_view.dart';
import 'package:music_player/features/music_map/town/town_life_painter.dart';
import 'package:music_player/features/music_map/town/town_painter.dart';
import 'package:music_player/features/music_map/town/town_signs.dart';
import 'package:music_player/features/music_map/town/town_walk.dart';
import 'package:music_player/features/music_map/walk/map_walk_view_model.dart';

import '../../../core/ui_test_kit.dart';
import '../town/town_test_kit.dart';
import 'map_visit_kit.dart';

/// Give a folder to look at the pictures: `--dart-define=MAP_PICTURES=<folder>`.
const _pictureFolder = String.fromEnvironment('MAP_PICTURES');

const _jazz = MapKind('Jazz');
const _pop = MapKind('Pop');
const _rock = MapKind('Rock');
const _blues = MapKind('Blues');
const _latin = MapKind('Latin');
const _threeStops = [_jazz, _pop, _rock];
const _sixStops = [_jazz, _pop, _rock, _blues, _pop, _latin];

MapWalkViewModel _walks(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(MusicMapPage)),
).read(mapWalkProvider.notifier);

Finder _painted<T extends CustomPainter>([bool Function(T painter)? isIt]) =>
    find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is T && (isIt?.call(w.painter! as T) ?? true),
    );

double _opacityOver(WidgetTester tester, Finder painted) => tester
    .widget<FadeTransition>(find.ancestor(of: painted, matching: find.byType(FadeTransition)).first)
    .opacity
    .value;

final _offWalkSigns = _painted<TownSignsPainter>((p) => p.signs.every((sign) => !sign.isOnWalk));

void main() {
  setUpAll(loadAppFonts);

  final map = madeUpMap(madeUpCounts);

  testWidgets('a new walk fades in, what it does not go to steps back, and no birds fly', (
    tester,
  ) async {
    final page = VisitedMap(tester, map);
    await page.show(disableAnimations: false);
    expect(_painted<BirdsPainter>(), findsOneWidget);
    expect(_painted<TownWalkPainter>(), findsNothing);

    _walks(tester).start(_threeStops, map);
    await tester.pump();
    await tester.pump();
    final line = _painted<TownWalkPainter>();
    expect(_opacityOver(tester, line), 0);
    expect(_opacityOver(tester, _painted<OffWalkPainter>()), 1);
    expect(_painted<BirdsPainter>(), findsNothing);
    await tester.pump(const Duration(milliseconds: 700));
    expect(_opacityOver(tester, line), inExclusiveRange(0.3, 1));
    expect(_opacityOver(tester, _painted<OffWalkPainter>()), closeTo(0.42, 0.001));
    expect(_opacityOver(tester, _offWalkSigns), closeTo(0.42, 0.001));
    await tester.pump(const Duration(milliseconds: 700));
    expect(_opacityOver(tester, line), 1);
  });

  testWidgets('with Remove animations a walk is there at once', (tester) async {
    final page = VisitedMap(tester, map);
    await page.show();
    _walks(tester).start(_threeStops, map);
    await tester.pump();
    await tester.pump();
    expect(_opacityOver(tester, _painted<TownWalkPainter>()), 1);
    expect(_opacityOver(tester, _painted<OffWalkPainter>()), closeTo(0.42, 0.001));
  });

  testWidgets('a cleared walk is gone from the town, and Undo brings it back', (tester) async {
    final page = VisitedMap(tester, map);
    await page.show();
    _walks(tester).start(_threeStops, map);
    await page.settle();
    expect(_painted<TownWalkPainter>(), findsOneWidget);
    await tester.tap(find.byTooltip(mapL10n.mapWalkClear));
    await page.settle();
    expect(_painted<TownWalkPainter>(), findsNothing);
    expect(_painted<OffWalkPainter>(), findsNothing);
    expect(_painted<TownPainter>((p) => p.walk == null), findsOneWidget);
    expect(_painted<TownSignsPainter>((p) => p.signs.any((s) => s.isOnWalk)), findsNothing);
    await tester.tap(find.text(mapL10n.undo));
    await page.settle();
    expect(_painted<TownWalkPainter>(), findsOneWidget);
  });

  testWidgets('while a walk fades in, nothing is painted or laid out again', (tester) async {
    final page = VisitedMap(tester, map);
    await page.show(disableAnimations: false);
    _walks(tester).start(_threeStops, map);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final still = [
      _painted<TownPainter>(),
      _painted<OffWalkPainter>(),
      _painted<TownWalkPainter>(),
      _offWalkSigns,
    ];
    final painters = [for (final part in still) tester.widget<CustomPaint>(part).painter];
    int paintings(Finder part) => tester
        .renderObject<RenderRepaintBoundary>(
          find.ancestor(of: part, matching: find.byType(RepaintBoundary)).first,
        )
        .debugAsymmetricPaintCount;
    final before = still.map(paintings).toList();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect([for (final part in still) tester.widget<CustomPaint>(part).painter], painters);
    expect(still.map(paintings), before);

    // A town that is built again keeps the walk it measured.
    TownWalk walk() =>
        (tester.widget<CustomPaint>(_painted<TownWalkPainter>()).painter! as TownWalkPainter).walk;
    final measured = walk();
    tester.element(find.byType(TownView)).markNeedsBuild();
    await tester.pump();
    expect(walk(), same(measured));
  });

  testWidgets('nothing shows through the sign of a place off the walk', (tester) async {
    final full = fullTowns().first;
    final page = VisitedMap(tester, full);
    await page.show(size: const Size(360, 1250));
    _walks(tester).start(full.songIdsByKind.keys.take(8).toList(), full);
    await page.settle();
    final signs = (tester.widget<CustomPaint>(_offWalkSigns).painter! as TownSignsPainter).signs;
    final town = tester.getTopLeft(find.byType(TownView));
    // Between the edge of the board and its words.
    final beside = [
      for (final sign in signs)
        for (var down = 10.0; down < sign.board.height - 10; down++)
          for (final aside in const [4.0, 6.0]) town + sign.board.topLeft + Offset(aside, down),
    ];
    final surface = MapColors.of(tester.element(find.byType(TownView))).surface;
    final colours = await page.coloursAt(beside);
    expect({for (final colour in colours) colour.toARGB32()}, {surface.toARGB32()});
  });

  testWidgets('a screen reader hears the stops of each neighbourhood, and the walk once', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final page = VisitedMap(tester, map);
    await page.show();
    _walks(tester).start(_sixStops, map);
    await page.settle();
    expect(find.bySemanticsLabel('Jazz, 50 songs, stop 1 of your walk. Visit it'), findsOneWidget);
    expect(find.bySemanticsLabel('Pop, 66 songs, stops 2, 5 of your walk. Visit it'), findsOne);
    expect(find.bySemanticsLabel('Classical, 120 songs. Visit it'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'Walk of 60 songs, 6 stops\.')), findsOneWidget);
    _walks(tester).clear();
    await page.settle();
    expect(find.bySemanticsLabel(RegExp('Walk of')), findsNothing);
    expect(find.bySemanticsLabel('Jazz, 50 songs. Visit it'), findsOneWidget);
    semantics.dispose();
  });

  final full = fullTowns().first;
  final far = full.songIdsByKind.keys.toList();
  for (final (name, map, stops) in <(String, MusicMap, List<MapKind>)>[
    ('3-stops', map, _threeStops),
    ('6-stops', map, _sixStops),
    ('24-places', full, [...far.take(8), far[1], far[8]]),
  ]) {
    for (final brightness in Brightness.values) {
      testWidgets('a walk draws: $name, ${brightness.name}', (tester) async {
        final page = VisitedMap(tester, map);
        final height = name == '24-places' ? 1250.0 : 760.0;
        await page.show(size: Size(360, height), brightness: brightness);
        _walks(tester).start(stops, map);
        await page.settle();
        expect(tester.takeException(), isNull);
        final line = tester.widget<CustomPaint>(_painted<TownWalkPainter>()).painter!;
        final walk = (line as TownWalkPainter).walk;
        expect(walk.stops, stops);
        final signs = [
          for (final part in tester.widgetList<CustomPaint>(_painted<TownSignsPainter>()))
            ...(part.painter! as TownSignsPainter).signs,
        ];
        expect(signs, hasLength(map.songIdsByKind.length));
        expect(walk.arrows, isNotEmpty);
        for (final arrow in walk.arrows) {
          expect(signs.any((sign) => sign.contains(arrow.middle)), isFalse);
        }
        if (_pictureFolder.isEmpty) return;
        await page.savePicture('$_pictureFolder/$name-${brightness.name}.png');
      });
    }
  }
}
