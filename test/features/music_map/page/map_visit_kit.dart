import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/data/queries/library_song.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/music_map/map_kind_names.dart';
import 'package:music_player/features/music_map/music_map_host.dart';
import 'package:music_player/features/music_map/music_map_provider.dart';
import 'package:music_player/features/music_map/page/music_map_page.dart';
import 'package:music_player/platform/artwork_cache.dart';
import 'package:music_player/platform/now_playing_song.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/shared/song_lists/library_songs.dart';

import '../../../core/ui_test_kit.dart';
import '../town/town_test_kit.dart';

final mapL10n = AppLocalizationsEn();

/// The mini player and the tabs under a page of the shell.
const shellBars = 140.0;

MusicMap madeUpMap(List<int> counts, {int notYet = 0}) => MusicMap(
  songIdsByKind: mapWith(counts).songIdsByKind,
  notYetSongIds: [for (var i = 0; i < notYet; i++) 100000 + i],
  mixSongIds: const [],
);

class _MapNotifier extends Notifier<MusicMap> {
  _MapNotifier(this._first);

  final MusicMap _first;

  @override
  MusicMap build() => _first;

  void change(MusicMap map) => state = map;
}

const _titles = ['Paper Lanterns', 'Night Bus', 'Glass Harbour', 'Slow Orchard', 'Tin Kites'];

LibrarySong _song(int id) => LibrarySong(
  id: id,
  mediaStoreId: id,
  title: '${_titles[id % _titles.length]} $id',
  artist: 'The Examples',
  album: 'Made up',
  relativePath: 'Music/',
  durationMs: 200000,
  dateAddedSec: 0,
);

/// The page "Music map" over a made-up map, opened from another page.
class VisitedMap {
  VisitedMap(this.tester, MusicMap map) : _map = NotifierProvider(() => _MapNotifier(map));

  final WidgetTester tester;
  final NotifierProvider<_MapNotifier, MusicMap> _map;
  final taps = <String>[];
  final _page = GlobalKey<NavigatorState>();

  /// [route] takes the place of a page without a host.
  Future<void> show({
    Size size = const Size(411, 800),
    double textScale = 1,
    bool disableAnimations = true,
    Brightness brightness = Brightness.light,
    bool hasCallbacks = true,
    int? playing,
    bool isAiOn = true,
    SettingsStore? settings,
    MusicMapHost host = const UnwiredMusicMapHost(),
    Route<void>? route,
    Locale? locale,
    AnalysisProgress? analysis,
  }) async {
    turn(size);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          aiEnabledProvider.overrideWithValue(isAiOn),
          sharedSettingsStoreProvider.overrideWithValue(settings ?? InMemorySettingsStore()),
          musicMapHostProvider.overrideWithValue(host),
          musicMapProvider.overrideWith((ref) => ref.watch(_map)),
          mapSongsOfKindProvider.overrideWith(
            (ref, kind) => [
              for (final (i, id) in ref.watch(_map).songIdsOf(kind).indexed)
                (song: _song(id), plays: 1000 - i),
            ],
          ),
          librarySongsProvider.overrideWith(
            (ref) => Stream.value([
              for (final songIds in ref.watch(_map).songIdsByKind.values)
                for (final id in songIds) _song(id),
            ]),
          ),
          nowPlayingSongProvider.overrideWith(
            (ref) => Stream.value((songId: playing, isPlaying: playing != null)),
          ),
          artworkProvider.overrideWith((ref, request) => null),
          if (analysis != null)
            analysisProgressProvider.overrideWith((ref) => Stream.value(analysis)),
        ],
        child: RepaintBoundary(
          child: themedApp(
            Navigator(
              key: _page,
              onGenerateInitialRoutes: (_, _) => [
                MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('before'))),
                route ??
                    MaterialPageRoute<void>(
                      builder: (_) => hasCallbacks
                          ? MusicMapPage(
                              onPlaySong: (kind, id) => taps.add('song ${kind.name} $id'),
                              onPlayKind: (kind) => taps.add('play ${kind.name}'),
                              onShowKindList: (kind) => taps.add('list ${kind.name}'),
                              onChooseFromList: () => taps.add('choose'),
                              onShowList: () => taps.add('list'),
                            )
                          : const MusicMapPage(),
                    ),
              ],
            ),
            textScale: textScale,
            disableAnimations: disableAnimations,
            brightness: brightness,
            locale: locale,
          ),
        ),
      ),
    );
    await settle();
  }

  void turn(Size size) {
    const pixelRatio = 3.0;
    usePhoneWindow(tester, size: size, pixelRatio: pixelRatio);
    tester.view.padding = const FakeViewPadding(
      top: 24 * pixelRatio,
      bottom: shellBars * pixelRatio,
    );
  }

  /// The covers never stop floating, so pumpAndSettle would not return.
  Future<void> settle([Duration time = const Duration(milliseconds: 900)]) async {
    const frame = Duration(milliseconds: 20);
    for (var passed = Duration.zero; passed < time; passed += frame) {
      await tester.pump(frame);
    }
  }

  Future<void> change(MusicMap map) async {
    ProviderScope.containerOf(
      tester.element(find.byType(MusicMapPage)),
    ).read(_map.notifier).change(map);
    await tester.pump();
    await tester.pump();
  }

  /// Android's Back.
  Future<void> back() async {
    await _page.currentState!.maybePop();
    await tester.pump();
  }

  RenderRepaintBoundary get _shown => tester.renderObject<RenderRepaintBoundary>(
    find.ancestor(of: find.byType(MaterialApp), matching: find.byType(RepaintBoundary)).first,
  );

  /// The colour that shows at each of [points] of the page.
  Future<List<Color>> coloursAt(List<Offset> points) async {
    final colours = <Color>[];
    await tester.runAsync(() async {
      final image = await _shown.toImage();
      final pixels = (await image.toByteData())!;
      for (final point in points) {
        final at = (point.dy.floor() * image.width + point.dx.floor()) * 4;
        final [red, green, blue, alpha] = [for (var i = 0; i < 4; i++) pixels.getUint8(at + i)];
        colours.add(Color.fromARGB(alpha, red, green, blue));
      }
    });
    return colours;
  }

  Future<void> savePicture(String path) async {
    await tester.runAsync(() async {
      final image = await _shown.toImage(pixelRatio: 3);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File(path)
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  String name(MapKind kind) => mapKindName(mapL10n, kind);
}
