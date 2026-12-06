import 'key_value_settings.dart';

/// The folders the user added to "Places to look for music" (Settings › Music folders, first
/// start › Other places), as MediaStore relative paths with a trailing slash (`Podcasts/`).
/// Music and Download are always looked in and are not saved here. Kept per phone: the paths
/// differ between phones. Null until first saved (see `MusicPlaces`).
class MusicPlacesStore {
  MusicPlacesStore(this._settings);

  final KeyValueSettings _settings;

  static const String addedKey = 'musicPlaces.added';

  Future<List<String>?> read() async {
    final saved = await _settings.read(addedKey);
    if (saved is! List) return null;
    return [
      for (final place in saved)
        if (place is String) place,
    ];
  }

  Future<void> write(List<String> places) => _settings.write(addedKey, places);
}
