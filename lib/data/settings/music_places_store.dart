import 'key_value_settings.dart';

/// The folders the user added to "Places to look for music" (Settings › Music folders, first
/// start › Other places), as MediaStore relative paths with a trailing slash (`Podcasts/`).
/// Null until first saved (see `MusicPlaces`). Music and Download are places from the start, so only
/// their removal is saved. Kept per phone: the paths differ between phones.
class MusicPlacesStore {
  MusicPlacesStore(this._settings);

  final KeyValueSettings _settings;

  static const String addedKey = 'musicPlaces.added';
  static const String removedKey = 'musicPlaces.removed';

  Future<List<String>?> read() => _placesAt(addedKey);

  Future<void> write(List<String> places) => _settings.write(addedKey, places, orTakeBack: true);

  /// Those of Music and Download that the user removed.
  Future<List<String>> readRemoved() async => await _placesAt(removedKey) ?? const [];

  Future<void> writeRemoved(List<String> places) =>
      _settings.write(removedKey, places, orTakeBack: true);

  Future<List<String>?> _placesAt(String key) async {
    final saved = await _settings.read(key);
    if (saved is! List) return null;
    return [
      for (final place in saved)
        if (place is String) place,
    ];
  }
}
