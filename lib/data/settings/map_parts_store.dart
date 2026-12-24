import '../music_map/map_kind.dart';
import 'key_value_settings.dart';

/// The parts that have a neighbourhood of their own on the music map, by name, so the town stays the
/// same from one opening to the next. In backups too: a new phone with the same music shows the same
/// town.
class MapPartsStore {
  MapPartsStore(this._settings);

  final KeyValueSettings _settings;

  static const String partsKey = 'musicMap.parts';

  /// Names this version of the app does not know, and those of the nine kinds, are left out.
  Future<List<MapKind>> read() async {
    final kinds = MapKind.values.asNameMap();
    return [
      for (final name in stringListOf(await _settings.read(partsKey)))
        if (kinds[name] case final part? when part.isPart) part,
    ];
  }

  Future<void> save(List<MapKind> parts) =>
      _settings.write(partsKey, [for (final part in parts) part.name]);
}
