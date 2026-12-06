import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/data/settings/music_places_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/music_folder_rules.dart';

final musicPlacesProvider = Provider<MusicPlaces>(
  (ref) => MusicPlaces(ref.watch(libraryRepositoryProvider), ref.watch(musicPlacesStoreProvider)),
);

/// "Places to look for music" (user decision, 2026-12-06): the app looks for songs only in Music,
/// Download and the folders the user added. Songs elsewhere are not shown until their folder is
/// added.
class MusicPlaces {
  MusicPlaces(this._repository, this._store);

  final LibraryRepository _repository;
  final MusicPlacesStore _store;

  /// The folders the user added, as `Podcasts/`.
  ///
  /// The first time this is read, a user who already has a library gets the top folder of every
  /// folder they picked that is outside Music and Download added as a place, so no song
  /// disappears when this version arrives. A new install starts with none.
  Future<List<String>> added() async {
    final saved = await _store.read();
    if (saved != null) return saved;
    final picked = await _repository.pickedFolders();
    final tops = <String>{
      for (final folder in picked)
        if (!isInMusicPlaces(folder.relativePath, defaultMusicPlaces))
          ?topFolderOf(folder.relativePath),
    };
    final migrated = tops.toList()..sort();
    await _store.write(migrated);
    return migrated;
  }

  /// Music, Download and the added folders.
  Future<List<String>> all() async => [...defaultMusicPlaces, ...await added()];

  /// The [listed] folders that are in a place.
  Future<List<MusicFolder>> filter(List<MusicFolder> listed) async {
    final places = await all();
    return [
      for (final folder in listed)
        if (isInMusicPlaces(folder.relativePath, places)) folder,
    ];
  }

  /// Adds [place] (`Podcasts/`). Returns false when it was already a place or inside one.
  Future<bool> add(String place) async {
    final normalised = normalisePlacePath(place);
    final current = await added();
    if (normalised.isEmpty || isInMusicPlaces(normalised, [...defaultMusicPlaces, ...current])) {
      return false;
    }
    await _store.write([...current, normalised]);
    return true;
  }

  /// Stops looking in [place]. Music and Download can't be removed.
  Future<void> remove(String place) async {
    final current = await added();
    await _store.write([
      for (final entry in current)
        if (normalisePlacePath(entry).toLowerCase() != normalisePlacePath(place).toLowerCase())
          entry,
    ]);
  }
}
