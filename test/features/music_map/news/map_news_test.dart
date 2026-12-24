import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/map_walk.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/data/settings/map_parts_store.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/music_map/list/map_list_view.dart';
import 'package:music_player/features/music_map/map_visit_request.dart';
import 'package:music_player/features/music_map/music_map_host.dart';
import 'package:music_player/features/music_map/news/map_news_card.dart';
import 'package:music_player/features/music_map/page/map_cards.dart';
import 'package:music_player/features/music_map/page/map_stage.dart';
import 'package:music_player/features/music_map/page/music_map_route.dart';
import 'package:music_player/features/music_map/walk/map_walk_card.dart';
import 'package:music_player/features/music_map/walk/map_walk_view_model.dart';

import '../../../core/ui_test_kit.dart';
import '../page/map_draw_kit.dart';
import '../page/map_visit_kit.dart';

/// Give a folder to look at the pictures: `--dart-define=MAP_PICTURES=<folder>`.
const _pictureFolder = String.fromEnvironment('MAP_PICTURES');

const _jpop = MapKind('Pop---J-pop');

/// Seven styles, the biggest first; the second has a long name.
const _seven = [
  _jpop,
  MapKind('Folk, World, & Country---African'),
  MapKind('Electronic---Trance'),
  MapKind('Rock---Punk'),
  MapKind('Pop---K-pop'),
  MapKind('Jazz---Fusion'),
  MapKind('Rock---Heavy Metal'),
];

const _playingWalk = 'Pop|Rock';

class _Host extends UnwiredMusicMapHost {
  const _Host();

  @override
  List<int>? songIdsOfPlayingWalk(String listKey) => const [1, 2, 101, 102];
}

class _FullDisk extends InMemorySettingsStore {
  @override
  Future<void> write(Map<String, Object?> settings) async => throw const FormatException('full');
}

/// A town of four genres, with 100 songs each, and [newParts].
MusicMap _town(List<MapKind> newParts) {
  const genres = [MapKind('Pop'), MapKind('Rock'), MapKind('Jazz'), MapKind('Electronic')];
  final kinds = [...genres, ...newParts];
  return MusicMap(
    songIdsByKind: {
      for (final (i, kind) in kinds.indexed)
        kind: [for (var n = 1; n <= (i < genres.length ? 100 : 40 - i); n++) i * 100 + n],
    },
    notYetSongIds: const [],
    mixSongIds: const [],
    newParts: newParts,
  );
}

void main() {
  setUpAll(loadAppFonts);

  final card = find.byType(MapNewsCard);
  final ok = find.descendant(of: card, matching: find.text(mapL10n.mapNewsOk));
  final bar = find.byType(MapTownBar).hitTestable();

  late InMemorySettingsStore settings;
  setUp(() => settings = InMemorySettingsStore());

  Object? seen() => settings.saved[MapPartsStore.seenKey];

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(MapStage)));

  Future<VisitedMap> open(
    WidgetTester tester, {
    List<MapKind> newParts = const [_jpop],
    String? openAt,
    Size size = const Size(411, 800),
    double textScale = 1,
    Brightness brightness = Brightness.light,
  }) async {
    final page = VisitedMap(tester, _town(newParts));
    await page.show(
      size: size,
      textScale: textScale,
      brightness: brightness,
      settings: settings,
      host: const _Host(),
      route: musicMapRoute(openAt: openAt),
    );
    return page;
  }

  testWidgets('the card stands in for the bar, and is saved as seen at once', (tester) async {
    await open(tester);
    expect(find.text('New in your town: J-pop'), findsOneWidget);
    expect(
      find.text('You have enough songs of this style for a neighbourhood of its own.'),
      findsOneWidget,
    );
    expect(bar, findsNothing);
    expect(seen(), [_jpop.name]);
  });

  testWidgets('the bar behind the card does nothing and is not read out', (tester) async {
    final handle = tester.ensureSemantics();
    for (final size in const [Size(411, 800), Size(740, 360)]) {
      await open(tester, size: size);
      final walk = find.descendant(of: find.byType(MapTownBar), matching: find.byType(PillButton));
      expect(card, findsOneWidget);
      expect(walk, findsOneWidget);
      expect(walk.hitTestable(), findsNothing);
      expect(find.semantics.byLabel(mapL10n.mapWalkButton), findsNothing);
    }
    handle.dispose();
  });

  testWidgets('nothing new: the bar', (tester) async {
    await open(tester, newParts: const []);
    expect(card, findsNothing);
    expect(bar, findsOneWidget);
    expect(settings.writeCount, 0);
  });

  testWidgets('OK brings the bar back', (tester) async {
    final page = await open(tester);
    await tester.tap(ok);
    await page.settle();
    expect(card, findsNothing);
    expect(bar, findsOneWidget);
    // A change of the map does not bring it back.
    await page.change(_town(const [_jpop, MapKind('Rock---Punk')]));
    expect(card, findsNothing);
  });

  testWidgets('after OK a walk can be drawn', (tester) async {
    final page = await open(tester);
    final walkButton = find.text(mapL10n.mapWalkButton).hitTestable();
    expect(ok.hitTestable(), findsOneWidget);
    expect(walkButton, findsNothing);
    await tester.tap(ok);
    await page.settle();
    expect(walkButton, findsOneWidget);
    await startDrawing(page);
    final finger = await tester.startGesture(middleOf(tester, const MapKind('Pop')));
    await finger.moveTo(middleOf(tester, const MapKind('Rock')));
    await finger.up();
    await page.settle();
    expect(find.byType(MapWalkCard).hitTestable(), findsOneWidget);
    expect(card, findsNothing);
  });

  testWidgets('gone after a neighbourhood was open', (tester) async {
    final page = await open(tester);
    containerOf(tester).read(mapVisitRequestProvider.notifier).request('Rock');
    await page.settle();
    await page.back();
    await page.settle();
    expect(card, findsNothing);
    expect(bar, findsOneWidget);
  });

  testWidgets('gone after a walk', (tester) async {
    final page = await open(tester);
    final walk = containerOf(tester).read(mapWalkProvider.notifier);
    walk.set(
      MapWalk.of(const [
        MapWalkStop(MapKind('Pop'), [1]),
        MapWalkStop(MapKind('Rock'), [101]),
      ])!,
    );
    await page.settle();
    expect(card, findsNothing);
    expect(find.byType(MapWalkCard).hitTestable(), findsOneWidget);
    walk.forget();
    await page.settle();
    expect(card, findsNothing);
    expect(bar, findsOneWidget);
  });

  testWidgets('gone after the list', (tester) async {
    final page = await open(tester);
    await tester.tap(find.byTooltip(mapL10n.mapShowAsList));
    await page.settle();
    expect(find.byType(MapListView), findsOneWidget);
    await page.back();
    await page.settle();
    expect(card, findsNothing);
    expect(bar, findsOneWidget);
  });

  for (final (place, key) in [('a neighbourhood', 'Rock'), ('a walk', _playingWalk)]) {
    testWidgets('opened with $place, it is not seen yet and waits for the town', (tester) async {
      final page = await open(tester, openAt: key);
      expect(card.hitTestable(), findsNothing);
      expect(seen(), isNull);
      if (key == _playingWalk) {
        expect(find.byType(MapWalkCard), findsOneWidget);
        containerOf(tester).read(mapWalkProvider.notifier).forget();
      } else {
        await page.back();
      }
      await page.settle();
      expect(ok.hitTestable(), findsOneWidget);
      expect(seen(), [_jpop.name]);
    });
  }

  testWidgets('a full disk: the card shows, closes and stays closed', (tester) async {
    settings = _FullDisk();
    final page = await open(tester);
    await tester.tap(ok);
    await page.settle();
    expect(tester.takeException(), isNull);
    expect(card, findsNothing);
    expect(bar, findsOneWidget);
  });

  testWidgets('no card with the AI features off', (tester) async {
    await VisitedMap(
      tester,
      _town(const [_jpop]),
    ).show(isAiOn: false, settings: settings, host: const _Host(), route: musicMapRoute());
    expect(card, findsNothing);
    expect(settings.writeCount, 0);
  });

  testWidgets('further down it is not seen before the user scrolls to it', (tester) async {
    await open(tester, newParts: _seven, size: const Size(360, 640), textScale: 2);
    expect(ok.hitTestable(), findsNothing);
    expect(seen(), isNull);
    await tester.ensureVisible(ok);
    await tester.pump();
    expect(seen(), [for (final part in _seven) part.name]);
  });

  testWidgets('up to three names, and of more the two biggest', (tester) async {
    for (final (count, names) in [
      (2, 'J-pop and African (Folk, world and country)'),
      (3, 'J-pop, African (Folk, world and country) and Trance'),
      (4, 'J-pop, African (Folk, world and country) and 2 more'),
      (7, 'J-pop, African (Folk, world and country) and 5 more'),
    ]) {
      await tester.pumpWidget(
        themedApp(MapNewsCard(parts: _seven.sublist(0, count), onClose: () {})),
      );
      expect(find.text('New in your town: $names'), findsOneWidget);
      expect(
        find.text('You have enough songs of these styles for neighbourhoods of their own.'),
        findsOneWidget,
      );
    }
  });

  testWidgets('a screen reader hears it by itself, and OK is a button of its own', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    expect(
      tester.getSemantics(find.text('New in your town: J-pop')),
      isSemantics(
        label:
            'New in your town: J-pop\n'
            'You have enough songs of this style for a neighbourhood of its own.',
        isLiveRegion: true,
      ),
    );
    expect(tester.getSemantics(ok), isSemantics(label: 'OK', isButton: true));
    semantics.dispose();
  });

  for (final (size, textScale, brightness) in [
    (const Size(360, 740), 1.0, Brightness.light),
    (const Size(360, 740), 1.0, Brightness.dark),
    (const Size(360, 640), 2.0, Brightness.light),
    (const Size(800, 360), 1.0, Brightness.light),
  ]) {
    for (final parts in [
      const [_jpop],
      _seven,
    ]) {
      final name =
          '${parts.length}-${size.width.round()}x${size.height.round()}'
          '-x$textScale-${brightness.name}';
      testWidgets('the whole card can be read and closed: $name', (tester) async {
        final page = await open(
          tester,
          newParts: parts,
          size: size,
          textScale: textScale,
          brightness: brightness,
        );
        if (_pictureFolder.isNotEmpty) await page.savePicture('$_pictureFolder/news-$name.png');
        final title = find.descendant(of: card, matching: find.textContaining('New in your town'));
        for (final part in [title, ok]) {
          await tester.ensureVisible(part);
          await page.settle();
          expect(part.hitTestable(), findsOneWidget);
        }
        if (_pictureFolder.isNotEmpty && textScale > 1) {
          await page.savePicture('$_pictureFolder/news-$name-end.png');
        }
        expect(tester.getSize(find.byType(TextButton)).height, greaterThanOrEqualTo(44));
        await tester.tap(ok);
        await page.settle();
        expect(card, findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
