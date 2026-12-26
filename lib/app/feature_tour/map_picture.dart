import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/map_colors.dart';
import '../../data/music_map/map_kind.dart';
import '../../data/music_map/music_map.dart';
import '../../features/music_map/page/town_view.dart';
import '../../features/music_map/town/town_painter.dart';
import 'tour_picture_parts.dart';

/// A small town of made-up neighbourhoods, drawn as the music map draws the user's own, with a walk
/// over three of them (prototype `.tr-art-map`). It reads nothing from the library.
class MapPicture extends StatefulWidget {
  const MapPicture({super.key});

  @override
  State<MapPicture> createState() => _MapPictureState();
}

class _MapPictureState extends State<MapPicture> {
  static const _indiePop = MapKind('Pop---Indie Pop');
  static const _jazz = MapKind('Jazz');
  static const _house = MapKind('Electronic---House');
  static const _rock = MapKind('Rock');

  static final MusicMap _map = _townOf({_indiePop: 48, _jazz: 21, _house: 36, _rock: 57});
  static const List<MapKind> _walk = [_indiePop, _jazz, _house];

  static const double _width = 320;
  static const double _height = 250;
  static const BorderRadius _corners = BorderRadius.all(Radius.circular(20));

  /// The map fades a walk in when it comes to a town without one.
  bool _hasWalk = false;

  /// The songs have ids that no real one has, or the house of the song playing would light up.
  static MusicMap _townOf(Map<MapKind, int> songsByKind) {
    var nextId = -1;
    return MusicMap(
      songIdsByKind: {
        for (final MapEntry(key: kind, value: songs) in songsByKind.entries)
          kind: [for (var i = 0; i < songs; i++) nextId--],
      },
      notYetSongIds: const [],
      mixSongIds: const [],
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _hasWalk = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasWalk = _hasWalk || AppMotion.isReduced(context);
    return TourPictureParts([
      ConstrainedBox(
        // Higher where large words need it.
        constraints: const BoxConstraints(maxWidth: _width, minHeight: _height),
        child: ClipRRect(
          borderRadius: _corners,
          child: CustomPaint(
            painter: GrassPainter(MapColors.of(context)),
            child: IgnorePointer(
              child: TownView(
                map: _map,
                label: l10n.featureMusicMapName,
                time: null,
                onVisit: (_) {},
                walkStops: hasWalk ? _walk : const [],
              ),
            ),
          ),
        ),
      ),
      TourCaption(icon: AppIcons.route, text: l10n.featureTourMapCaption),
    ]);
  }
}
