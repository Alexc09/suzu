import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/features/music_map/inside/inside_view.dart';
import 'package:music_player/features/music_map/inside/round_button.dart';
import 'package:music_player/features/music_map/page/map_cards.dart';
import 'package:music_player/features/music_map/page/music_map_page.dart';
import 'package:music_player/features/music_map/page/town_view.dart';
import 'package:music_player/features/music_map/town/town_life_painter.dart';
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
    bool glides = false,
  }) async {
    final page = VisitedMap(tester, madeUpMap(counts));
    await page.show(hasCallbacks: hasCallbacks, disableAnimations: !glides);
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

  group('the glide', () {
    double opacityOf(WidgetTester tester, Finder part) => tester
        .widget<FadeTransition>(
          find.ancestor(of: part, matching: find.byType(FadeTransition, skipOffstage: false)).first,
        )
        .opacity
        .value;

    /// Where the middle of [kind]'s patch is on screen.
    Offset middleOf(WidgetTester tester, MapKind kind) {
      final drawing = tester.renderObject<RenderBox>(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is TownPainter,
          skipOffstage: false,
        ),
      );
      final place = _scene(tester).neighbourhoods.firstWhere((n) => n.kind == kind).place;
      return drawing.localToGlobal(place.centre);
    }

    double scaleOf(WidgetTester tester) => tester
        .widget<Transform>(
          find.descendant(of: _town, matching: find.byType(Transform, skipOffstage: false)).first,
        )
        .transform
        .getMaxScaleOnAxis();

    const loudRock = MapKind.loudRock;

    testWidgets('brings the patch to the middle, then the songs; and back the same way', (
      tester,
    ) async {
      final page = await shown(tester, glides: true);
      final home = middleOf(tester, loudRock);
      final middle = tester.getCenter(_town);
      expect((home - middle).distance, greaterThan(40));
      await tester.tapAt(_patch(tester, loudRock));
      await tester.pump();
      expect((middleOf(tester, loudRock) - home).distance, lessThan(1), reason: 'starts at home');
      expect(opacityOf(tester, _town), 1);
      await tester.pump(const Duration(milliseconds: 190));
      expect(opacityOf(tester, _town), inExclusiveRange(0.4, 0.7));
      expect(opacityOf(tester, _inside), 0);
      expect((middleOf(tester, loudRock) - home).distance, greaterThan(20));
      await tester.pump(const Duration(milliseconds: 200));
      expect(opacityOf(tester, _inside), inExclusiveRange(0.3, 0.7));
      await tester.pump(const Duration(milliseconds: 240));
      expect(opacityOf(tester, _town), 0);
      expect(opacityOf(tester, _inside), 1);
      expect((middleOf(tester, loudRock) - middle).distance, lessThan(1));
      final place = _scene(tester).neighbourhoods.firstWhere((n) => n.kind == loudRock).place;
      final box = tester.renderObject<RenderBox>(_town).size;
      expect(
        scaleOf(tester) * place.radius * 2.1,
        moreOrLessEquals((box.width - 24) < box.height ? box.width - 24 : box.height, epsilon: 0.5),
      );

      await page.back();
      expect(opacityOf(tester, _inside), 1);
      await tester.pump(const Duration(milliseconds: 340));
      expect(opacityOf(tester, _inside), inExclusiveRange(0.3, 0.7));
      expect(find.text(mapL10n.mapTapHint).hitTestable(), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 290));
      await tester.pump();
      expectTown();
      expect(opacityOf(tester, _town), 1);
      expect((middleOf(tester, loudRock) - home).distance, lessThan(0.01));
    });

    testWidgets('turned round on the way it goes on from where it is', (tester) async {
      final page = await shown(tester, glides: true);
      await tester.tapAt(_patch(tester, loudRock));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final (scale, town, inside) = (
        scaleOf(tester),
        opacityOf(tester, _town),
        opacityOf(tester, _inside),
      );
      expect(inside, isPositive);
      await page.back();
      expect(scaleOf(tester), moreOrLessEquals(scale, epsilon: 0.001));
      expect(opacityOf(tester, _town), moreOrLessEquals(town, epsilon: 0.001));
      expect(opacityOf(tester, _inside), moreOrLessEquals(inside, epsilon: 0.001));
      await page.settle();
      expectTown();
    });

    testWidgets('another neighbourhood tapped while one goes out starts at the whole town', (
      tester,
    ) async {
      final page = await shown(tester, glides: true);
      await tester.tapAt(_patch(tester, loudRock));
      await page.settle();
      await page.back();
      await tester.pump(const Duration(milliseconds: 560));
      expect(_inside, findsOneWidget, reason: 'still going out');
      await tester.tapAt(middleOf(tester, MapKind.softBallads) - const Offset(0, 12));
      await tester.pump();
      expect(tester.widget<MapInsideBar>(find.byType(MapInsideBar)).kind, MapKind.softBallads);
      expect(scaleOf(tester), 1);
      expect(opacityOf(tester, _inside), 0);
      await page.settle();
      expect(opacityOf(tester, _inside), 1);
    });

    testWidgets("open, the town's clock stands still; closed, nothing of the inside runs on", (
      tester,
    ) async {
      final page = await shown(tester, glides: true);
      final time = _painter<TownLifePainter>(tester).time;
      Finder birds() =>
          find.byWidgetPredicate((w) => w is CustomPaint && w.painter is BirdsPainter);
      expect(birds(), findsOneWidget);
      await tester.tapAt(_patch(tester, loudRock));
      await tester.pump();
      final stoppedAt = time.value;
      expect(birds(), findsNothing);
      await page.settle(const Duration(seconds: 2));
      expect(time.value, stoppedAt);
      expect(tester.binding.transientCallbackCount, isPositive, reason: 'the covers float');

      await page.back();
      await page.settle();
      expect(time.value, greaterThan(stoppedAt));
      expect(birds(), findsOneWidget);
      expect(find.byType(RoundButton, skipOffstage: false), findsNothing);
      expect(tester.binding.transientCallbackCount, 0);
    });

    testWidgets('with Remove animations it opens and closes at once', (tester) async {
      final page = await opened(tester);
      expect(opacityOf(tester, _inside), 1);
      expect(opacityOf(tester, _town), 0);
      await page.settle(const Duration(milliseconds: 100));
      expect(tester.binding.transientCallbackCount, 0);
      await page.back();
      expectTown();
      expect(opacityOf(tester, _town), 1);
    });
  });
}
