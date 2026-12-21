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
/// added. Music and Download can be removed too (user, 2026-12-19).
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

  /// Those of Music and Download that the user removed.
  Future<List<String>> removedDefaults() async {
    final removed = await _store.readRemoved();
    return [
      for (final place in defaultMusicPlaces)
        if (removed.any((entry) => isSamePlace(entry, place))) place,
    ];
  }

  /// Music and Download, unless removed, and the added folders.
  Future<List<String>> all() async {
    final removed = await removedDefaults();
    return [
      for (final place in defaultMusicPlaces)
        if (!removed.contains(place)) place,
      ...await added(),
    ];
  }

  /// The [listed] folders that are in a place.
  Future<List<MusicFolder>> filter(List<MusicFolder> listed) async {
    final places = await all();
    return [
      for (final folder in listed)
        if (isInMusicPlaces(folder.relativePath, places)) folder,
    ];
  }

  /// Adds [place] (`Podcasts/`), or brings back a removed Music or Download. Returns false when it
  /// was already a place or inside one.
  ///
  /// An added folder goes at [at] in the list (Undo puts it back where it was), else last.
  Future<bool> add(String place, {int? at}) async {
    final normalised = normalisePlacePath(place);
    if (normalised.isEmpty || isInMusicPlaces(normalised, await all())) return false;
    if (_isDefault(normalised)) {
      await _store.writeRemoved([
        for (final removed in await removedDefaults())
          if (!isSamePlace(removed, normalised)) removed,
      ]);
    } else {
      final current = await added();
      await _store.write(
        [...current]..insert((at ?? current.length).clamp(0, current.length), normalised),
      );
    }
    return true;
  }

  /// Stops looking in [place]. Returns where an added folder was in the list, so Undo can put it
  /// back there (null for Music and Download, which keep their own place).
  Future<int?> remove(String place) async {
    if (_isDefault(place)) {
      final removed = {...await removedDefaults()};
      await _store.writeRemoved([
        for (final entry in defaultMusicPlaces)
          if (removed.contains(entry) || isSamePlace(entry, place)) entry,
      ]);
      return null;
    }
    final current = await added();
    await _store.write([
      for (final entry in current)
        if (!isSamePlace(entry, place)) entry,
    ]);
    final index = current.indexWhere((entry) => isSamePlace(entry, place));
    return index < 0 ? null : index;
  }

  static bool _isDefault(String place) =>
      defaultMusicPlaces.any((entry) => isSamePlace(entry, place));
}
