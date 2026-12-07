import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/music_folder_rules.dart';
import 'package:music_player/platform/providers.dart';

import 'library_scan_view_model.dart';
import 'music_folder_choices.dart';
import 'music_folder_picker_view_model.dart';
import 'music_places.dart';

/// App-wide, so the Undo of a message works after the page that showed it has closed.
final musicPlaceChangesProvider = Provider<MusicPlaceChanges>(MusicPlaceChanges.new);

/// Adds and removes the places to look for music. A change shows on the folder page if it is
/// open, and scans the library again at once, except at the first start before any folder was
/// saved (the first scan follows then).
class MusicPlaceChanges {
  MusicPlaceChanges(this._ref);

  final Ref _ref;

  MusicPlaces get _places => _ref.read(musicPlacesProvider);

  /// Shows Android's folder picker and adds the picked folder.
  Future<PlacePick> pick() async {
    final String? picked;
    try {
      picked = await _ref.read(libraryServiceProvider).pickMusicPlace();
    } on MusicPlaceNotSupportedException {
      return const PlacePick(PlacePickOutcome.notSupported);
    }
    if (picked == null) return const PlacePick(PlacePickOutcome.cancelled);
    if (!await _places.add(picked)) {
      return PlacePick(PlacePickOutcome.alreadyListed, place: picked);
    }
    final folders = await _changed();
    return PlacePick(
      PlacePickOutcome.added,
      place: picked,
      songCount: folders
          .where((folder) => isInMusicPlaces(folder.relativePath, [picked!]))
          .map((folder) => folder.songCount)
          .sum,
    );
  }

  /// Adds [place] (`Podcasts/`), unless it is already a place or inside one.
  Future<void> add(String place) async {
    if (await _places.add(place)) await _changed();
  }

  /// Stops looking in [place]; its folders leave the checklist.
  Future<void> remove(String place) async {
    await _places.remove(place);
    await _changed();
  }

  /// The folders of the places as they are now.
  Future<List<MusicFolder>> _changed() async {
    final folders = await _places.filter(
      await _ref.read(libraryServiceProvider).listMusicFolders(),
    );
    final addedPlaces = await _places.added();
    final isChosen = await _ref.read(musicFolderChoicesProvider).tickedPaths(folders) != null;
    if (_ref.read(musicFolderPickerProvider.exists)) {
      _ref
          .read(musicFolderPickerProvider.notifier)
          .showPlaces(folders: folders, addedPlaces: addedPlaces, isRescanned: isChosen);
    }
    if (isChosen) unawaited(_ref.read(libraryScanProvider.notifier).scanAfterChange());
    return folders;
  }
}

enum PlacePickOutcome { cancelled, notSupported, alreadyListed, added }

/// What "Add a folder" did: [place] is the picked folder (`Podcasts/`) and [songCount] the songs
/// found in it (only for [PlacePickOutcome.added]).
class PlacePick {
  const PlacePick(this.outcome, {this.place, this.songCount = 0});

  final PlacePickOutcome outcome;
  final String? place;
  final int songCount;
}
