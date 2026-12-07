import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/home/home_carousel.dart';
import 'package:music_player/features/home/home_state.dart';
import 'package:music_player/features/home/recent_row_geometry.dart';
import 'package:music_player/features/home/recent_row_motion.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';

RecentRowGeometry _geometry({double width = 360, int cards = 8, bool isPlain = false}) =>
    RecentRowGeometry(rowWidth: width - 32, cardCount: cards, isPlain: isPlain);

void main() {
  group('sizes and places', () {
    test('360 dp: large 176, medium 92, small 44, with 8 between', () {
      final g = _geometry();
      expect(g.boxAt(0, 0), (left: 0, width: 176));
      expect(g.boxAt(0, 1), (left: 184, width: 92));
      expect(g.boxAt(0, 2), (left: 284, width: 44));
    });

    test('the second-last card is in the middle and the last one at the right', () {
      final g = _geometry();
      expect([for (final i in [5, 6, 7]) g.boxAt(6, i).width], [44, 176, 92]);
      expect([for (final i in [5, 6, 7]) g.boxAt(7, i).width], [44, 92, 176]);
      expect(g.boxAt(7, 7).left + g.boxAt(7, 7).width, 328);
    });

    test('the row is always full, at rest and half-way', () {
      final g = _geometry();
      for (var p = 0.0; p <= 7; p += 0.25) {
        final boxes = [for (var i = 0; i < 8; i++) g.boxAt(p, i)];
        final inView = boxes.where((b) => b.left < 328 + 16 && b.left + b.width > -16).toList();
        expect(inView.first.left, lessThanOrEqualTo(0), reason: 'p = $p');
        expect(inView.last.left + inView.last.width, greaterThanOrEqualTo(328), reason: 'p = $p');
      }
    });

    test('one card is large + 8 of travel, and at least 75% of that near the end', () {
      final g = _geometry();
      expect(g.stops[1], 184);
      expect(g.stops[7] - g.stops[6], 138);
      for (final p in [0.0, 0.5, 3.2, 6.9, 7.0]) {
        expect(g.cardsAt(g.travelAt(p)), closeTo(p, 1e-9));
      }
    });

    test('one or two songs fill the row', () {
      expect(_geometry(cards: 1).boxAt(0, 0), (left: 0, width: 328));
      final two = _geometry(cards: 2);
      expect(two.boxAt(0, 0).width + 8 + two.boxAt(0, 1).width, 328);
      expect(two.boxAt(1, 0), (left: 0, width: 92));
    });
  });

  group('after the release', () {
    int card(double p, double speed, {int from = 2}) {
      final g = _geometry();
      return RecentRowMotion.cardAfterRelease(
        geometry: g,
        travel: g.travelAt(p),
        speed: speed,
        from: from,
      );
    }

    test('slow: 35% of the way changes card', () {
      expect(card(2.34, 0.2), 2);
      expect(card(2.36, 0.2), 3);
      expect(card(1.64, -0.2), 1);
      expect(card(1.66, -0.2), 2);
    });

    test('a flick goes to the next card, but not past one it only just reached', () {
      expect(card(2.1, 0.3), 3);
      expect(card(1.9, -0.3), 1);
      expect(card(3.1, 0.3), 3);
    });

    test('the ends give like rubber, and the finger can be found back', () {
      expect(RecentRowMotion.give(-100, 1000, 360), closeTo(-47.72, 0.01));
      expect(RecentRowMotion.ungive(RecentRowMotion.give(1100, 1000, 360), 1000, 360), closeTo(1100, 1e-6));
    });

    test('speed counts the last 80 ms, and is 0 after the finger stopped', () {
      final speed = RecentRowSpeed();
      for (var ms = 0; ms <= 200; ms += 10) {
        speed.add(Duration(milliseconds: ms), ms < 100 ? 0 : (ms - 100) * 1.0);
      }
      expect(speed.at(const Duration(milliseconds: 205)), closeTo(1, 1e-9));
      expect(speed.at(const Duration(milliseconds: 300)), 0);
    });
  });

  group('the row', () {
    final songs = [
      for (var i = 0; i < 6; i++)
        HomeSong(id: i, mediaStoreId: 100 + i, title: 'Song $i', artist: 'Made-up Band'),
    ];
    final played = <int>[];
    setUp(played.clear);

    Future<void> show(
      WidgetTester tester, {
      bool reducedMotion = false,
      double textScale = 1,
    }) async {
      await loadAppFonts();
      usePhoneWindow(tester, size: const Size(360, 800));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [libraryServiceProvider.overrideWithValue(FakeLibraryService())],
          child: themedApp(
            Align(
              alignment: Alignment.topCenter,
              child: HomeCarousel(songs: songs, onPlay: played.add),
            ),
            disableAnimations: reducedMotion,
            textScale: textScale,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Rect shown(WidgetTester tester, int i) {
      final clip = find.ancestor(of: find.text('Song $i'), matching: find.byType(ClipRRect)).first;
      final render = tester.renderObject<RenderBox>(clip);
      final rect = tester.widget<ClipRRect>(clip).clipper!.getClip(render.size).outerRect;
      return rect.shift(render.localToGlobal(Offset.zero));
    }

    testWidgets('a tap on a card that is not in front brings it there and plays it', (
      tester,
    ) async {
      await show(tester);
      expect(shown(tester, 0), const Rect.fromLTWH(16, 0, 176, 220));
      await tester.tapAt(shown(tester, 1).center);
      await tester.pumpAndSettle();
      expect(played, [1]);
      expect(shown(tester, 1), const Rect.fromLTWH(16, 0, 176, 220));
    });

    testWidgets('a slow drag over 35% of the way changes card and plays nothing', (tester) async {
      await show(tester);
      await tester.timedDragFrom(
        const Offset(200, 100),
        const Offset(-120, 0),
        const Duration(seconds: 2),
      );
      await tester.pumpAndSettle();
      expect(shown(tester, 1).left, 16);
      expect(played, isEmpty);
    });

    testWidgets('touching the moving row catches it and is not a tap', (tester) async {
      await show(tester);
      await tester.flingFrom(const Offset(200, 100), const Offset(-60, 0), 800);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final finger = await tester.startGesture(const Offset(100, 100));
      final held = shown(tester, 1).left;
      await tester.pump(const Duration(milliseconds: 80));
      expect(shown(tester, 1).left, held);
      await finger.up();
      await tester.pumpAndSettle();
      expect(played, isEmpty);
      expect(shown(tester, 1).left, 16);
    });

    testWidgets('reduced motion: every card keeps its size', (tester) async {
      await show(tester, reducedMotion: true);
      expect(shown(tester, 0), const Rect.fromLTWH(16, 0, 176, 220));
      expect(shown(tester, 1), const Rect.fromLTWH(200, 0, 176, 220));
    });

    testWidgets('TalkBack: each card says what it plays, and the row can be scrolled', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await show(tester, textScale: 2);
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('Play Song 0'), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Recently played')),
        isSemantics(hasScrollLeftAction: true, hasScrollRightAction: false),
      );
      semantics.dispose();
    });
  });
}
