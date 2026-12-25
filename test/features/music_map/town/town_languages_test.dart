import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show TextPainter, TextSpan;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/features/music_map/map_kind_names.dart';
import 'package:music_player/features/music_map/town/town_height.dart';
import 'package:music_player/features/music_map/town/town_signs.dart';

import '../../../core/ui_test_kit.dart';
import 'town_test_kit.dart';

/// Narrow and usual phones upright, and the town beside its column on a phone on its side.
const _rooms = [Size(320, 400), Size(360, 460), Size(436, 280)];

/// The places whose names are translated: every genre, "Other music", and the styles that carry
/// their genre's name.
List<MapKind> _translated(AppLocalizations l10n) => [
  for (final kind in everyKind)
    if (!kind.isStyle || mapKindName(l10n, kind).contains('(')) kind,
];

/// [kinds] with a mix of big, small and tiny places.
MusicMap _mapOf(List<MapKind> kinds, Random random) => MusicMap(
  songIdsByKind: {
    for (final (i, kind) in kinds.indexed)
      kind: [
        for (
          var n = random.nextInt(4) == 0 ? 1 + random.nextInt(3) : 3 + random.nextInt(300);
          n > 0;
          n--
        )
          1000 * i + n,
      ],
  },
  notYetSongIds: const [],
  mixSongIds: const [],
);

/// The towns of a language: every genre at once, a full town of its longest names, and full and
/// half full ones of any translated names.
Iterable<MusicMap> _towns(AppLocalizations l10n) sync* {
  final random = Random(7);
  final names = _translated(l10n);
  yield _mapOf([
    for (final kind in names)
      if (!kind.isStyle) kind,
  ], random);
  final byLength = [...names]
    ..sort((a, b) => mapKindName(l10n, b).length.compareTo(mapKindName(l10n, a).length));
  yield _mapOf(byLength.take(24).toList(), random);
  for (final places in const [5, 12, 24]) {
    yield _mapOf((names..shuffle(random)).take(places).toList(), random);
  }
}

/// Japanese, Chinese and Korean may break a line anywhere.
final _breaksAnywhere = RegExp(r'[\u3040-\u30ff\u4e00-\u9fff\uac00-\ud7af]');

/// Left and right of a sign's words.
const _signPadding = 18.0;

double _widestWord(String words, SignStyle style) => (TextPainter(
  text: TextSpan(text: words, style: style.name),
  textDirection: TextDirection.ltr,
  textScaler: style.scaler,
)..layout()).minIntrinsicWidth;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAppFonts);

  for (final locale in AppLocalizations.supportedLocales) {
    final l10n = lookupAppLocalizations(locale);

    test('${locale.languageCode}: no sign covers a neighbour or leaves the town', () {
      for (final scale in const [1.0, largestSignScale]) {
        for (final room in _rooms) {
          for (final map in _towns(l10n)) {
            final stops = map.songIdsByKind.keys.take(6).toList();
            for (final walk in [const <MapKind>[], stops]) {
              final town = townOf(map, room, textScale: scale, stops: walk, words: l10n);
              expect(town.signs, hasLength(map.songIdsByKind.length));
              expect(townFaults(town), isEmpty, reason: '$room x$scale, ${map.songIdsByKind.keys}');
            }
          }
        }
      }
    });

    test('${locale.languageCode}: no word on a sign is broken', () {
      final broken = <String>{};
      for (final scale in const [1.0, largestSignScale]) {
        final style = signStyle(scale);
        for (final room in _rooms) {
          for (final kind in everyKind) {
            final name = mapKindName(l10n, kind);
            if (_breaksAnywhere.hasMatch(name)) continue;
            // A sign with an empty line of songs is as wide as its name.
            final sign = measureSign(
              name: name,
              songs: 100,
              songsWords: (_) => '',
              smallWords: l10n.mapSmallSign,
              townWidth: room.width,
              style: style,
            );
            if (_widestWord(name, style) > sign.board.width - _signPadding + 0.6) {
              broken.add('$name, x$scale, ${room.width}');
            }
          }
        }
      }
      expect(broken, isEmpty, reason: broken.join('\n'));
    });
  }
}
