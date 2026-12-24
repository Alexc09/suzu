import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/features/music_map/inside/inside_view.dart';
import 'package:music_player/features/music_map/inside/round_button.dart';
import 'package:music_player/features/music_map/page/map_cards.dart';
import 'package:music_player/features/music_map/page/music_map_page.dart';
import 'package:music_player/features/music_map/page/town_view.dart';
import 'package:music_player/features/music_map/town/town_painter.dart';
import 'package:music_player/features/music_map/town/town_scene.dart';
import 'package:music_player/features/music_map/town/town_signs.dart';

import '../../../core/ui_test_kit.dart';
import '../town/town_test_kit.dart';
import 'map_visit_kit.dart';

final _inside = find.byType(InsideView);
final _town = find.byType(TownView, skipOffstage: false);

T _painter<T extends CustomPainter>(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint, skipOffstage: false))
    .map((paint) => paint.painter)
    .whereType<T>()
    .single;

TownScene _scene(WidgetTester tester) => _painter<TownPainter>(tester).scene;

Offset _patch(WidgetTester tester, MapKind kind) {
  final place = _scene(tester).neighbourhoods.firstWhere((n) => n.kind == kind).place;
  return tester.getTopLeft(_town) + place.centre - Offset(0, place.radiusY * 0.6);
}

/// In the box of the open neighbourhood, but on no cover.
Offset _besideCovers(WidgetTester tester) => tester.getRect(_inside).topLeft + const Offset(6, 6);

void main() {
  setUpAll(loadAppFonts);

  Future<VisitedMap> shown(
    WidgetTester tester, {
    List<int> counts = madeUpCounts,
    bool hasCallbacks = true,
  }) async {
    final page = VisitedMap(tester, madeUpMap(counts));
    await page.show(hasCallbacks: hasCallbacks);
    return page;
  }

  Future<VisitedMap> opened(WidgetTester tester, {bool hasCallbacks = true}) async {
    final page = await shown(tester, hasCallbacks: hasCallbacks);
    await tester.tapAt(_patch(tester, MapKind.calmPiano));
    await tester.pump();
    expect(_inside, findsOneWidget);
    return page;
  }

  void expectTown() {
    expect(_inside, findsNothing);
    expect(find.byType(MapInsideBar), findsNothing);
    expect(find.text(mapL10n.mapTapHint).hitTestable(), findsOneWidget);
  }

  testWidgets('a tap on a patch opens it, with its name, its line and its songs', (tester) async {
    final page = await opened(tester);
    final name = page.name(MapKind.calmPiano);
    expect(find.descendant(of: _inside, matching: find.text(name)), findsOneWidget);
    expect(find.descendant(of: find.byType(MapInsideBar), matching: find.text(name)), findsOne);
    expect(
      find.text('${mapL10n.mapSongs(madeUpCounts[0])} · Slow, quiet pieces, mostly piano'),
      findsOneWidget,
    );
    expect(find.text(mapL10n.mapTapHint).hitTestable(), findsNothing);

    final first = tester.widget<RoundButton>(find.byType(RoundButton).first).key! as ValueKey;
    await tester.tap(find.byType(RoundButton).first);
    await tester.tap(find.byKey(const ValueKey('more')));
    await tester.tap(find.text(mapL10n.mapListPlayKind(name)));
    expect(page.taps, ['song calmPiano ${first.value}', 'list calmPiano', 'play calmPiano']);
    expect(_inside, findsOneWidget, reason: 'a tap on a cover closes nothing');
  });

  testWidgets('a tap on a sign and a screen reader open it too', (tester) async {
    final handle = tester.ensureSemantics();
    final page = await shown(tester);
    final sign = _painter<TownSignsPainter>(tester).signs.last;
    await tester.tapAt(tester.getTopLeft(_town) + sign.board.center);
    await tester.pump();
    expect(tester.widget<MapInsideBar>(find.byType(MapInsideBar)).kind, sign.kind);
    await page.back();
    tester.semantics.tap(
      find.semantics.byLabel(
        mapL10n.mapVisitLabel(
          page.name(MapKind.brightPop),
          mapL10n.mapSongs(madeUpCounts[MapKind.brightPop.index]),
        ),
      ),
    );
    await tester.pump();
    expect(tester.widget<MapInsideBar>(find.byType(MapInsideBar)).kind, MapKind.brightPop);
    handle.dispose();
  });

  testWidgets('the arrow, the title bar and Back close it; only the next Back leaves the page', (
    tester,
  ) async {
    final page = await opened(tester);
    final ways = <Future<void> Function()>[
      () => tester.tap(find.byTooltip(mapL10n.mapBackToTown)),
      () => tester.tap(find.byTooltip(mapL10n.back)),
      page.back,
    ];
    for (final close in ways) {
      if (_inside.evaluate().isEmpty) await tester.tapAt(_patch(tester, MapKind.calmPiano));
      await tester.pump();
      expect(_inside, findsOneWidget);
      await close();
      await page.settle();
      expectTown();
    }
    await page.back();
    await page.settle();
    expect(find.byType(MusicMapPage), findsNothing);
  });

  testWidgets('a tap beside the covers closes it; a drag or a flick that ends there does not', (
    tester,
  ) async {
    final page = await opened(tester);
    final beside = _besideCovers(tester);
    final cover = tester.getCenter(find.byType(RoundButton).first);
    await tester.dragFrom(cover, beside - cover);
    await page.settle();
    expect(_inside, findsOneWidget, reason: 'drag');
    await tester.flingFrom(
      tester.getCenter(find.byType(RoundButton).at(3)),
      const Offset(-120, -200),
      2500,
    );
    await page.settle();
    expect(_inside, findsOneWidget, reason: 'flick');
    await tester.dragFrom(beside, const Offset(120, 0));
    await page.settle();
    expect(_inside, findsOneWidget, reason: 'a drag over the ground');

    final finger = await tester.startGesture(tester.getCenter(find.byType(RoundButton).first));
    await finger.moveBy(const Offset(30, 0));
    await tester.tapAt(beside);
    await tester.pump();
    expect(_inside, findsOneWidget, reason: 'a second finger during a drag');
    await finger.up();
    await page.settle();
    expect(page.taps, isEmpty);

    await tester.tapAt(beside);
    await page.settle();
    expectTown();
  });

  testWidgets('without callbacks: no Play, and covers and "and N more" are only words', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await opened(tester, hasCallbacks: false);
    expect(
      find.descendant(of: find.byType(MapInsideBar), matching: find.byType(PillButton)),
      findsNothing,
    );
    expect(
      tester.widgetList<RoundButton>(find.byType(RoundButton)).map((button) => button.onTap),
      everyElement(isNull),
    );
    expect(find.semantics.byLabel('Night Bus 1, The Examples'), findsOneWidget);
    await tester.tap(find.byType(RoundButton).first);
    await tester.pump();
    expect(_inside, findsOneWidget);
    handle.dispose();
  });

  testWidgets('the town stands still behind it, whatever the bars need', (tester) async {
    final page = await shown(tester);
    final box = tester.getRect(_town);
    final scene = _scene(tester);
    await tester.tapAt(_patch(tester, MapKind.calmPiano));
    await page.settle();
    expect(tester.getRect(_town), box);
    expect(_scene(tester), same(scene));
    expect(tester.getRect(_inside).bottom, lessThan(tester.getRect(find.byType(MapInsideBar)).top));
  });
}
