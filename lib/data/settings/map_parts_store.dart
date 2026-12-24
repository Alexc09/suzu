import '../music_map/map_kind.dart';
import 'key_value_settings.dart';

/// The styles that have a neighbourhood of their own on the music map, by name, so the town stays
/// the same from one opening to the next. In backups too: a new phone with the same music shows the
/// same town.
class MapPartsStore {
  MapPartsStore(this._settings);

  final KeyValueSettings _settings;

  static const String partsKey = 'musicMap.parts';

  /// Whatever is not a style of a known genre is left out.
  Future<List<MapKind>> read() async => [
    for (final name in stringListOf(await _settings.read(partsKey)))
      if (MapKind(name) case final kind when kind.isStyle && kind.isKnown) kind,
  ];

  Future<void> save(List<MapKind> parts) =>
      _settings.write(partsKey, [for (final part in parts) part.name]);
}
