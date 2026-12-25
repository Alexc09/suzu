import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/pressable.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/features/music_map/inside/round_button.dart';
import 'package:music_player/features/music_map/music_map_host.dart';
import 'package:music_player/features/music_map/news/map_news_card.dart';
import 'package:music_player/features/music_map/page/map_cards.dart';
import 'package:music_player/features/music_map/page/music_map_list_page.dart';
import 'package:music_player/features/music_map/page/music_map_route.dart';
import 'package:music_player/features/music_map/walk/map_walk_card.dart';
import 'package:music_player/features/music_map/walk/map_walk_places.dart';
import 'package:music_player/features/music_map/walk/map_walk_sheet.dart';
import 'package:music_player/features/music_map/draw/walk_draw_bar.dart';

import '../../core/ui_test_kit.dart';
import '../../features/music_map/page/map_visit_kit.dart';
import 'layout_faults.dart';
import 'layout_test_kit.dart';

const Size _sideways = Size(780, 360);

/// The made-up songs of [VisitedMap] and their artist.
final RegExp _songNames = RegExp(
  'The Examples|Paper Lanterns|Night Bus|Glass Harbour|Slow Orchard|Tin Kites',
);

/// Places whose names are the longest in one language or another, the one opened first.
const _places = [
  MapKind('Funk / Soul---Rhythm & Blues'),
  MapKind('Stage & Screen'),
  MapKind('Folk, World, & Country'),
  MapKind('Electronic---Modern Classical'),
  MapKind('Brass & Military'),
  MapKind("Children's"),
  MapKind('Classical---Contemporary'),
  MapKind('Funk / Soul---Contemporary R&B'),
  MapKind('Electronic---Experimental'),
  MapKind.other,
];

/// Of the first four places.
const _walkSongs = [1, 2, 1001, 1002, 2001, 2002, 3001];

MusicMap _town({List<MapKind> newParts = const []}) => MusicMap(
  songIdsByKind: {
    for (final (i, kind) in _places.indexed)
      kind: [for (var n = 1; n <= 120 - 11 * i; n++) i * 1000 + n],
  },
  notYetSongIds: [for (var n = 0; n < 423; n++) 50000 + n],
  failedSongIds: const [60001, 60002, 60003],
  mixSongIds: const [70001, 70002],
  newParts: newParts,
);

const _nothing = MusicMap(songIdsByKind: {}, notYetSongIds: [1, 2, 3], mixSongIds: []);

class _Host extends UnwiredMusicMapHost {
  const _Host();

  @override
  List<int>? songIdsOfPlayingWalk(String listKey) => _walkSongs;
}

/// Opens one state of the map anew in every language and size, and fails with a list of all faults.
Future<void> _check(
  WidgetTester tester,
  String name, {
  required MusicMap map,
  Finder? shows,
  Route<void> Function()? route,
  AnalysisProgress? analysis,
  Future<void> Function(VisitedMap page)? then,
}) async {
  final faults = <String>{};
  for (final (size, textScale) in [
    (narrowPhone, 1.0),
    (narrowPhone, largeTextScale),
    (_sideways, 1.0),
  ]) {
    for (final language in layoutLanguages) {
      final where =
          '$name $language ${(textScale * 100).round()}%${size == _sideways ? ' sideways' : ''}';
      await tester.pumpWidget(const SizedBox());
      final page = VisitedMap(tester, map);
      await page.show(
        size: size,
        textScale: textScale,
        locale: Locale(language),
        host: const _Host(),
        analysis: analysis,
        route: (route ?? musicMapRoute)(),
      );
      await then?.call(page);
      if (shows != null) expect(shows, findsWidgets, reason: where);
      for (final fault in await _faultsToTheEnd(tester, where)) {
        if (!_songNames.hasMatch(fault)) faults.add('$where $fault');
      }
      for (Object? error; (error = tester.takeException()) != null;) {
        faults.add('$where ${'$error'.split('\n').first}');
      }
    }
  }
  expectNoLayoutFaults(faults);
}

Future<Set<String>> _faultsToTheEnd(WidgetTester tester, String where) async {
  final list = tester
      .stateList<ScrollableState>(find.byType(Scrollable).hitTestable())
      .where((list) => list.position.axis == Axis.vertical && list.position.maxScrollExtent > 0)
      .lastOrNull
      ?.position;
  // Opening a state may have scrolled it.
  list?.jumpTo(0);
  await tester.pump();
  await tester.pump();
  final faults = layoutFaults(tester);
  await takeLayoutPicture(tester, '$where 0');
  if (list == null) return faults;
  for (var step = 1; list.pixels < list.maxScrollExtent - 1 && step < 60; step++) {
    list.jumpTo((list.pixels + list.viewportDimension * 0.6).clamp(0, list.maxScrollExtent));
    await tester.pump();
    await tester.pump();
    faults.addAll(layoutFaults(tester));
    if (step < 4) await takeLayoutPicture(tester, '$where $step');
  }
  return faults;
}

/// Every state of the music map holds its words in every language, at normal and at large text, and
/// on a phone on its side.
void main() {
  setUpAll(loadAppFonts);

  testWidgets('Map without songs', (tester) async {
    await _check(
      tester,
      'Map empty',
      map: _nothing,
      analysis: const AnalysisProgress(
        activity: AnalysisActivity.notRunning,
        analysedCount: 0,
        songCount: 3,
      ),
    );
  });

  testWidgets('Town with signs', (tester) async {
    await _check(tester, 'Map town', map: _town(), shows: find.byType(MapTownBar));
  });

  testWidgets('Drawing a walk', (tester) async {
    await _check(
      tester,
      'Map draw',
      map: _town(),
      shows: find.byType(WalkDrawBar).hitTestable(),
      then: (page) async {
        final button = find.descendant(of: find.byType(MapTownBar), matching: find.byType(InkWell));
        await tester.ensureVisible(button.first);
        await page.settle();
        await tester.tap(button.first);
        await page.settle();
      },
    );
  });

  // The second has the widest words of the bar's title.
  for (final place in [_places.first, _places[3], _places[6]]) {
    testWidgets('Inside a neighbourhood: ${place.name}', (tester) async {
      await _check(
        tester,
        'Map inside ${place.name}',
        map: _town(),
        shows: find.byType(MoreButton),
        route: () => musicMapRoute(openAt: place.name),
      );
    });
  }

  testWidgets('List', (tester) async {
    await _check(
      tester,
      'Map list',
      map: _town(),
      route: () => MaterialPageRoute<void>(builder: (_) => const MusicMapListPage()),
    );
  });

  testWidgets('Card of a walk', (tester) async {
    await _check(
      tester,
      'Map walk',
      map: _town(),
      shows: find.byType(MapWalkCard),
      route: () => musicMapRoute(openAt: _places.take(4).map((kind) => kind.name).join('|')),
    );
  });

  testWidgets('Sheet of a walk', (tester) async {
    await _check(
      tester,
      'Map walk sheet',
      map: _town(),
      shows: find.byType(MapWalkSheet),
      then: (page) async {
        final context = tester.element(find.byType(MapTownBar));
        unawaited(showMapWalkSheet(context, _town()));
        await page.settle();
        for (final place in const [0, 1, 2]) {
          final tile = find
              .descendant(of: find.byType(MapWalkPlaces), matching: find.byType(Pressable))
              .at(place);
          await tester.ensureVisible(tile);
          await page.settle();
          await tester.tap(tile);
          await page.settle();
        }
      },
    );
  });

  testWidgets('New in your town', (tester) async {
    await _check(
      tester,
      'Map news',
      map: _town(newParts: _places.take(3).toList()),
      shows: find.byType(MapNewsCard),
    );
  });
}
