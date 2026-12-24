import '../music_map/map_kind.dart';
import 'key_value_settings.dart';

/// The styles that have a neighbourhood of their own on the music map, by name, so the town stays
/// the same from one opening to the next. In backups too: a new phone with the same music shows the
/// same town.
class MapPartsStore {
  MapPartsStore(this._settings);

  final KeyValueSettings _settings;

  static const String partsKey = 'musicMap.parts';

  /// Every style whose own neighbourhood the user knows of, by name, also when it has none now:
  /// one that comes back is not new again.
  static const String seenKey = 'musicMap.seenParts';

  /// Whatever is not a style of a known genre is left out.
  Future<List<MapKind>> read() async => [
    for (final name in stringListOf(await _settings.read(partsKey)))
      if (MapKind(name) case final kind when kind.isStyle && kind.isKnown) kind,
  ];

  /// Saves [parts], in one write with the ones that are also [seen] from now on. Null [seen] leaves
  /// what is seen as it is.
  Future<void> save(List<MapKind> parts, {Iterable<MapKind>? seen}) async => _settings.writeAll({
    partsKey: [for (final part in parts) part.name],
    if (seen != null) seenKey: await _seenWith(seen),
  });

  /// Null when nothing was ever saved as seen: the map was never open, or only in a version of the
  /// app that did not save it.
  Future<Set<MapKind>?> readSeen() async => switch (await _settings.read(seenKey)) {
    final List<Object?> names => {for (final name in stringListOf(names)) MapKind(name)},
    _ => null,
  };

  Future<void> addSeen(Iterable<MapKind> parts) async =>
      _settings.write(seenKey, await _seenWith(parts));

  /// Only ever added to, and names this version does not know stay.
  Future<List<String>> _seenWith(Iterable<MapKind> parts) async => {
    ...stringListOf(await _settings.read(seenKey)),
    for (final part in parts) part.name,
  }.toList();
}
