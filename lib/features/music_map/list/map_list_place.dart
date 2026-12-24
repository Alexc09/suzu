import 'package:flutter/foundation.dart';

import '../../../data/music_map/map_kind.dart';

/// One group of songs in the map's list.
@immutable
sealed class MapListPlace {
  const MapListPlace();
}

/// The songs of one neighbourhood.
final class MapListKind extends MapListPlace {
  const MapListKind(this.kind);

  final MapKind kind;

  @override
  bool operator ==(Object other) => other is MapListKind && other.kind == kind;

  @override
  int get hashCode => kind.hashCode;
}

/// "Not on the map yet": the songs that are still to analyse.
final class MapListNotYet extends MapListPlace {
  const MapListNotYet();

  @override
  bool operator ==(Object other) => other is MapListNotYet;

  @override
  int get hashCode => (MapListNotYet).hashCode;
}

/// "Couldn't be analysed": the songs whose analysis failed.
final class MapListFailed extends MapListPlace {
  const MapListFailed();

  @override
  bool operator ==(Object other) => other is MapListFailed;

  @override
  int get hashCode => (MapListFailed).hashCode;
}
