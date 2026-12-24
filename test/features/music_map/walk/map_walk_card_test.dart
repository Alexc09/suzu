import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/features/music_map/page/map_cards.dart';
import 'package:music_player/features/music_map/walk/map_walk_card.dart';

import '../../../core/ui_test_kit.dart';
import 'walk_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  final taps = <String>[];
  setUp(taps.clear);

  Future<void> show(
    WidgetTester tester,
    List<MapKind> stops, {
    Size size = const Size(411, 891),
    double textScale = 1,
    Brightness brightness = Brightness.light,
    Duration duration = const Duration(hours: 3, minutes: 32),
    bool hasWalk = true,
  }) async {
    usePhoneWindow(tester, size: size);
    await tester.pumpWidget(
      RepaintBoundary(
        child: themedApp(
          SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: MapWalkFoot(
              isSideways: false,
              bar: MapTownBar(onWalk: () => taps.add('walk')),
              card: hasWalk
                  ? MapWalkCard(
                      walk: walkOver(stops),
                      duration: duration,
                      onPlay: () => taps.add('play'),
                      onSave: () => taps.add('save'),
                      onClear: () => taps.add('clear'),
                    )
                  : null,
            ),
          ),
          textScale: textScale,
          brightness: brightness,
        ),
      ),
    );
  }

  String routeOf(Iterable<MapKind> stops) => stops.map(walkName).join(' → ');

  testWidgets('names up to four stops, and of more the first and the last', (tester) async {
    await show(tester, walkPlaces.sublist(0, 4));
    expect(find.text('4 songs along your walk · 4 stops'), findsOneWidget);
    expect(find.text('3 h 32 min · ${routeOf(walkPlaces.take(4))}'), findsOneWidget);

    await show(tester, walkPlaces.sublist(0, 5));
    expect(
      find.text('3 h 32 min · ${walkName(walkPlaces[0])} → … → ${walkName(walkPlaces[4])}'),
      findsOneWidget,
    );
  });

  testWidgets('a screen reader hears every stop, by itself when the walk is new', (tester) async {
    final semantics = tester.ensureSemantics();
    await show(tester, walkPlaces.sublist(0, 6));
    expect(
      tester.getSemantics(find.text('6 songs along your walk · 6 stops')),
      isSemantics(
        label:
            '6 songs along your walk · 6 stops. 3 h 32 min · '
            '${walkPlaces.take(6).map(walkName).join(', ')}',
        isLiveRegion: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('its buttons call, and the bar behind it does not', (tester) async {
    await show(tester, walkPlaces.sublist(0, 2));
    await tester.tap(find.text('Play'));
    await tester.tap(find.text('Save as playlist'));
    await tester.tap(find.byTooltip('Clear the walk'));
    expect(taps, ['play', 'save', 'clear']);
    expect(find.text(walkL10n.mapWalkButton).hitTestable(), findsNothing);
    await expectAccessibleTapTargets(tester);
  });

  testWidgets('without a walk the bar shows and works', (tester) async {
    await show(tester, const [], hasWalk: false);
    await tester.tap(find.text(walkL10n.mapWalkButton));
    expect(taps, ['walk']);
  });

  testWidgets('songs of unknown length still take a minute', (tester) async {
    await show(tester, walkPlaces.sublist(0, 2), duration: Duration.zero);
    expect(find.textContaining('1 min · '), findsOneWidget);
  });

  testWidgets('keeps every word with large text on a small phone', (tester) async {
    await show(tester, walkPlaces.sublist(0, 4), size: const Size(320, 640), textScale: 2);
    expect(tester.takeException(), isNull);
    final card = tester.getRect(find.byType(MapWalkCard));
    for (final words in [
      'Play',
      'Save as playlist',
      '3 h 32 min · ${routeOf(walkPlaces.take(4))}',
    ]) {
      final text = tester.getRect(find.text(words));
      expect(card.contains(text.topLeft) && card.contains(text.bottomRight), isTrue, reason: words);
    }
    await expectAccessibleTapTargets(tester);
    await saveWalkPicture(tester, 'card-320-large');
  });

  for (final brightness in Brightness.values) {
    testWidgets('pictures and heights, ${brightness.name}', (tester) async {
      for (final (name, stops) in [('two', 2), ('four', 4), ('many', 9)]) {
        await show(tester, walkPlaces.sublist(0, stops), brightness: brightness);
        await tester.pumpAndSettle();
        await saveWalkPicture(tester, 'card-$name-${brightness.name}');
        final card = tester.getSize(find.byType(MapWalkCard)).height;
        final bar = tester.getSize(find.byType(MapTownBar, skipOffstage: false)).height;
        debugPrint('$name: card $card, bar $bar');
      }
    });
  }
}
