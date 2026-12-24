import '../../../data/music_map/map_kind.dart';
import '../../../data/music_map/music_map.dart';
import 'map_list_place.dart';

/// Songs a section shows until "Show all".
const mapListShortLength = 4;

/// One section of the map's list, with only songs that are in the library.
class MapListSection {
  const MapListSection({required this.place, required this.songIds, required this.isOpen});

  final MapListPlace place;

  /// All its songs, in the map's order.
  final List<int> songIds;

  /// Whether "Show all" was tapped.
  final bool isOpen;

  bool get canOpen => songIds.length > mapListShortLength;

  List<int> get shownSongIds =>
      isOpen || !canOpen ? songIds : songIds.sublist(0, mapListShortLength);
}

/// Which sections the list has, and in which order. The order stays as it was when the list opened:
/// sections that change places while songs are analysed would move under the user's finger.
class MapListOrder {
  final List<MapKind> _kinds = [];
  final Map<int, MapListPlace> _lastPlaces = {};
  MusicMap? _map;

  /// Takes over [map]: a kind it did not have before goes below the others.
  void follow(MusicMap map) {
    final before = _map;
    if (identical(before, map)) return;
    final newKinds = map.songIdsByKind.keys.where((kind) => !_kinds.contains(kind)).toList()
      ..sort((a, b) {
        final bySize = map.songIdsOf(b).length.compareTo(map.songIdsOf(a).length);
        return bySize != 0 ? bySize : a.compareTo(b);
      });
    _kinds.addAll(newKinds);
    if (before != null) _rememberSongsThatLeft(before, map);
    _map = map;
  }

  void _rememberSongsThatLeft(MusicMap before, MusicMap now) {
    final present = _songsByPlace(now).values.expand((songIds) => songIds).toSet();
    for (final MapEntry(key: place, value: songIds) in _songsByPlace(before).entries) {
      for (final songId in songIds) {
        if (!present.contains(songId)) _lastPlaces[songId] = place;
      }
    }
  }

  /// Every section, also a kind that has no songs any more.
  List<MapListSection> sections({
    required bool Function(int songId) isPresent,
    required Set<MapListPlace> open,
  }) => [
    for (final MapEntry(key: place, value: songIds) in _songsByPlace(_map!).entries)
      MapListSection(
        place: place,
        songIds: songIds.where(isPresent).toList(),
        isOpen: open.contains(place),
      ),
  ];

  /// The section [songId] is in, or was in when it left the map.
  MapListPlace? placeOf(int songId) {
    for (final MapEntry(key: place, value: songIds) in _songsByPlace(_map!).entries) {
      if (songIds.contains(songId)) return place;
    }
    return _lastPlaces[songId];
  }

  Map<MapListPlace, List<int>> _songsByPlace(MusicMap map) => {
    for (final kind in _kinds) MapListKind(kind): map.songIdsOf(kind),
    const MapListNotYet(): map.notYetSongIds,
    const MapListFailed(): map.failedSongIds,
  };
}
