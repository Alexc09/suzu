import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/features/music_map/draw/walk_draw_bar.dart';
import 'package:music_player/features/music_map/page/town_view.dart';
import 'package:music_player/features/music_map/town/town_painter.dart';

import '../../../core/ui_test_kit.dart';
import '../town/town_test_kit.dart';
import 'map_draw_kit.dart';
import 'map_visit_kit.dart';

/// Give a folder to look at the pictures: `--dart-define=MAP_PICTURES=<folder>`.
const _pictureFolder = String.fromEnvironment('MAP_PICTURES');

const _phone = Size(360, 740);
const _sideways = Size(800, 360);

/// The least room between two buttons.
const _buttonGap = 8.0;

void main() {
  setUpAll(loadAppFonts);

  Future<void> picture(VisitedMap page, String name) async {
    if (_pictureFolder.isNotEmpty) await page.savePicture('$_pictureFolder/$name.png');
  }

  /// What shows between the title bar and the mini player.
  Rect stageOf(WidgetTester tester) {
    final view = tester.getRect(find.byType(Scrollable).first);
    return Rect.fromLTRB(view.left, view.top, view.right, view.bottom - shellBars);
  }

  void expectWholeBar(WidgetTester tester, String hint) {
    final bar = find.byType(WalkDrawBar);
    final stage = stageOf(tester);
    final town = tester.getRect(find.byType(TownView));
    final place = tester.getRect(bar);
    expect(place.overlaps(town), isFalse, reason: 'the bar covers the end of the town');
    for (final words in [hint, mapL10n.mapDrawChooseFromList, mapL10n.mapWalkCancel]) {
      final text = find.descendant(of: bar, matching: find.text(words));
      final room = tester.getRect(text);
      expect(room.top, greaterThanOrEqualTo(stage.top), reason: words);
      expect(room.bottom, lessThanOrEqualTo(stage.bottom), reason: words);
      expect(tester.renderObject<RenderParagraph>(text).didExceedMaxLines, isFalse);
    }
    Rect button(String words) =>
        tester.getRect(find.ancestor(of: find.text(words), matching: find.byType(PillButton)));
    final list = button(mapL10n.mapDrawChooseFromList);
    final cancel = button(mapL10n.mapWalkCancel);
    expect(list.inflate(_buttonGap - 1).overlaps(cancel), isFalse);
  }

  for (final (name, size, textScale) in [
    ('360', _phone, 1.0),
    ('360-x2', _phone, 2.0),
    ('800x360', _sideways, 1.0),
  ]) {
    for (final brightness in Brightness.values) {
      testWidgets('the whole bar shows, beside or under the town: $name ${brightness.name}', (
        tester,
      ) async {
        final file = 'draw-$name-${brightness.name}';
        final page = VisitedMap(tester, madeUpMap(madeUpCounts));
        await page.show(size: size, textScale: textScale, brightness: brightness);
        await startDrawing(page);
        final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
        final canScroll = scroll.maxScrollExtent > 0;
        // Under the town the bar covers a part of it until the page is at its end.
        if (size == _phone) scroll.jumpTo(scroll.maxScrollExtent);
        await tester.pump();
        expectWholeBar(tester, canScroll ? mapL10n.mapDrawScrollHint : mapL10n.mapDrawHint);
        final stage = stageOf(tester);
        final places = [
          for (final n in painterOf<TownPainter>(tester).scene.neighbourhoods)
            if (middleOf(tester, n.kind) case final middle when stage.contains(middle)) middle,
        ];
        final three = [places[0], places[1], places.last];
        final finger = await tester.startGesture(three.first);
        await drawOver(tester, finger, three);
        await picture(page, '$file-three');
        await drawOver(tester, finger, [three.last, ...places]);
        await picture(page, '$file-many');
        await finger.cancel();
        await tester.tapAt(three.first);
        await page.settle();
        expectWholeBar(tester, mapL10n.mapDrawTooFewStops);
        await picture(page, '$file-warning');
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final brightness in Brightness.values) {
    testWidgets('24 places, scrolled while drawing: ${brightness.name}', (tester) async {
      final page = VisitedMap(tester, fullTowns().first);
      await page.show(size: _phone, brightness: brightness);
      await picture(page, 'full-${brightness.name}-idle');
      await startDrawing(page);
      await picture(page, 'full-${brightness.name}-drawing');
      final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      scroll.jumpTo(scroll.maxScrollExtent);
      await tester.pump();
      await picture(page, 'full-${brightness.name}-drawing-end');
      final low = tester.getRect(find.byType(WalkDrawBar)).top - 80;
      const top = Offset(200, 100);
      final up = [Offset(60, low), Offset(300, low - 80), Offset(100, low - 180), top];
      final finger = await tester.startGesture(up.first);
      await drawOver(tester, finger, up);
      await page.settle(const Duration(milliseconds: 500));
      await picture(page, 'full-${brightness.name}-scrolling');
      await page.settle(const Duration(seconds: 4));
      await drawOver(tester, finger, const [top, Offset(300, 200), Offset(80, 260)]);
      await picture(page, 'full-${brightness.name}-top');
      await finger.cancel();
      expect(tester.takeException(), isNull);
    });
  }
}
