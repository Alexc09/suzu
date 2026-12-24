import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/min_touch_target.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/features/music_map/walk/map_walk_sheet.dart';
import 'package:music_player/features/music_map/walk/map_walk_stop_list.dart';

import '../../../core/ui_test_kit.dart';
import 'walk_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  late List<List<MapKind>?> answers;
  setUp(() => answers = []);

  Future<void> open(
    WidgetTester tester, {
    MusicMap? map,
    Size size = const Size(411, 891),
    double textScale = 1,
    Brightness brightness = Brightness.light,
  }) async {
    usePhoneWindow(tester, size: size);
    await tester.pumpWidget(
      ProviderScope(
        child: RepaintBoundary(
          child: themedApp(
            Builder(
              builder: (context) => TextButton(
                onPressed: () async =>
                    answers.add(await showMapWalkSheet(context, map ?? walkMap(walkPlaces))),
                child: const Text('open'),
              ),
            ),
            textScale: textScale,
            brightness: brightness,
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  /// The tile of [kind], also while it can't be added.
  Finder tile(MapKind kind) =>
      find.bySemanticsLabel(RegExp('^Add ${RegExp.escape(walkName(kind))}(,| \\()'));

  Future<void> add(WidgetTester tester, MapKind kind) async {
    await tester.ensureVisible(tile(kind));
    await tester.pumpAndSettle();
    await tester.tap(tile(kind));
    await tester.pumpAndSettle();
  }

  Finder remove(int number, MapKind kind) =>
      find.byTooltip('Remove stop $number, ${walkName(kind)}');

  final [a, b, c, ...] = walkPlaces;

  testWidgets('gives the stops in the order they were tapped, also one that comes again', (
    tester,
  ) async {
    await open(tester);
    for (final kind in [b, a, b]) {
      await add(tester, kind);
    }
    expect(find.text('3 stops.'), findsOneWidget);
    await tester.tap(find.text('Start the walk'));
    await tester.pumpAndSettle();
    expect(answers, [
      [b, a, b],
    ]);
  });

  testWidgets('needs two stops to start, and Cancel gives none', (tester) async {
    await open(tester);
    Future<void> tapStart() async {
      await tester.tap(find.text('Start the walk'));
      await tester.pumpAndSettle();
      expect(answers, isEmpty);
    }

    expect(find.text('No stops yet. Tap a neighbourhood below.'), findsOneWidget);
    expect(find.text('Add 2 stops or more.'), findsOneWidget);
    await tapStart();
    await add(tester, a);
    expect(find.text('1 stop. Add one more to start.'), findsOneWidget);
    await tapStart();
    await add(tester, b);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(answers, [null]);
  });

  testWidgets('the last stop can not come twice in a row', (tester) async {
    await open(tester);
    await add(tester, a);
    await add(tester, a);
    expect(find.text('1 stop. Add one more to start.'), findsOneWidget);
    await add(tester, b);
    await add(tester, a);
    expect(find.text('3 stops.'), findsOneWidget);
  });

  testWidgets('× takes a stop away', (tester) async {
    await open(tester);
    for (final kind in [a, b, c]) {
      await add(tester, kind);
    }
    // Just beside the button as drawn: a finger's touch area is bigger.
    final cross = find.ancestor(of: remove(2, b), matching: find.byType(MinTouchTarget));
    await tester.tapAt(tester.getRect(cross).centerRight + const Offset(5, 0));
    await tester.pumpAndSettle();
    expect(remove(1, a), findsOneWidget);
    expect(remove(2, c), findsOneWidget);
    expect(find.text('2 stops.'), findsOneWidget);
  });

  testWidgets('a full walk takes no more stops, and says so', (tester) async {
    await open(tester);
    final most = const MusicMapTuning().mostWalkStops;
    for (var i = 0; i < most; i++) {
      await add(tester, walkPlaces[i % 3]);
    }
    expect(find.text('$most stops. That is the most a walk can have.'), findsOneWidget);
    final last = walkPlaces[(most - 1) % 3];
    expect(remove(most, last).hitTestable(), findsOneWidget, reason: 'the newest stop is in view');
    await saveWalkPicture(tester, 'sheet-full');
    await add(tester, walkPlaces[5]);
    expect(remove(most + 1, walkPlaces[5]), findsNothing);
    await tester.tap(remove(most, last));
    await tester.pumpAndSettle();
    expect(find.text('${most - 1} stops.'), findsOneWidget);
  });

  testWidgets('leaves out a neighbourhood without songs', (tester) async {
    await open(
      tester,
      map: MusicMap(
        songIdsByKind: {
          a: const [1],
          b: const [],
          c: const [2],
        },
        notYetSongIds: const [],
        mixSongIds: const [],
      ),
    );
    expect(tile(a), findsOneWidget);
    expect(tile(b), findsNothing);
  });

  testWidgets('a screen reader can make a walk', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    expect(
      tester.getSemantics(tile(a)),
      isSemantics(
        label: 'Add ${walkName(a)}, 11 songs',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    Future<void> doubleTap(Finder finder) async {
      tester.binding.performSemanticsAction(
        SemanticsActionEvent(
          type: SemanticsAction.tap,
          viewId: tester.view.viewId,
          nodeId: tester.getSemantics(finder).id,
        ),
      );
      await tester.pumpAndSettle();
    }

    await doubleTap(tile(a));
    expect(
      tester.getSemantics(tile(a)),
      isSemantics(
        label: 'Add ${walkName(a)} (it is the last stop already)',
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
        hasTapAction: false,
      ),
    );
    await doubleTap(tile(b));
    expect(tester.getSemantics(find.text('2 stops.')), isSemantics(isLiveRegion: true));
    expect(
      tester.getSemantics(remove(1, a)),
      isSemantics(tooltip: 'Remove stop 1, ${walkName(a)}', isButton: true, hasTapAction: true),
    );
    await expectAccessibleTapTargets(tester);
    await doubleTap(find.text('Start the walk'));
    expect(answers, [
      [a, b],
    ]);
    semantics.dispose();
  });

  testWidgets('with large text on a small phone every tile and button can be reached', (
    tester,
  ) async {
    await open(tester, size: const Size(320, 640), textScale: 2);
    await saveWalkPicture(tester, 'sheet-320-large');
    for (final kind in walkPlaces.take(18)) {
      await add(tester, kind);
    }
    await add(tester, walkPlaces.last);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byType(MapWalkStopList));
    await tester.pumpAndSettle();
    await saveWalkPicture(tester, 'sheet-320-large-stops');
    await expectAccessibleTapTargets(tester);
    await tester.tap(find.text('Start the walk'));
    await tester.pumpAndSettle();
    expect(answers.single, [...walkPlaces.take(18), walkPlaces.last]);
  });

  for (final (size, textScale) in [
    (const Size(411, 891), 1.0),
    (const Size(360, 640), 1.0),
    (const Size(411, 891), 1.3),
    (const Size(320, 640), 1.3),
    (const Size(320, 640), 2.0),
    (const Size(891, 411), 1.0),
  ]) {
    testWidgets('no name is broken inside a word on $size at $textScale', (tester) async {
      await open(tester, size: size, textScale: textScale);
      for (final kind in walkPlaces) {
        final name = find.text(walkName(kind));
        final word = tester.renderObject<RenderBox>(name).getMinIntrinsicWidth(double.infinity);
        expect(tester.getSize(name).width, greaterThanOrEqualTo(word - 0.5), reason: '$kind');
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets('pictures, ${brightness.name}', (tester) async {
      await open(tester, brightness: brightness);
      await saveWalkPicture(tester, 'sheet-empty-${brightness.name}');
      for (final kind in [a, walkPlaces[5], walkPlaces[4], a]) {
        await add(tester, kind);
      }
      await saveWalkPicture(tester, 'sheet-stops-${brightness.name}');
    });
  }
}
