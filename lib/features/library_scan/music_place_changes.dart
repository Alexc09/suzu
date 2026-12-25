import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/data/settings/settings_providers.dart';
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
    return add(picked);
  }

  /// Adds [place] (`Podcasts/`), or brings back a removed Music or Download. An added folder goes
  /// at [at] in the list (Undo), else last.
  Future<PlacePick> add(String place, {int? at}) async {
    final removedDefault = (await _places.removedDefaults()).firstWhereOrNull(
      (removed) => isSamePlace(removed, place),
    );
    if (!await _places.add(place, at: at)) {
      return PlacePick(
        PlacePickOutcome.alreadyListed,
        place: place,
        songCount: _songsIn(place, await _foldersOfPlaces()),
      );
    }
    final folders = await _changed();
    if (removedDefault != null) {
      return PlacePick(PlacePickOutcome.broughtBack, place: removedDefault);
    }
    return PlacePick(PlacePickOutcome.added, place: place, songCount: _songsIn(place, folders));
  }

  static int _songsIn(String place, List<MusicFolder> folders) => folders
      .where((folder) => isInMusicPlaces(folder.relativePath, [place]))
      .map((folder) => folder.songCount)
      .sum;

  Future<List<MusicFolder>> _foldersOfPlaces() async =>
      _places.filter(await _ref.read(libraryServiceProvider).listMusicFolders());

  /// Stops looking in [place]; its folders leave the checklist. Returns where an added folder was
  /// in the list (see [MusicPlaces.remove]).
  Future<int?> remove(String place) async {
    final index = await _places.remove(place);
    await _changed();
    return index;
  }

  /// As [remove]; the returned function brings [place] back where it was, with the ticks that its
  /// folders had on the folder page.
  Future<Future<void> Function()> removeWithUndo(String place) async {
    final ticked = _ref.read(musicFolderPickerProvider.exists)
        ? _ref.read(musicFolderPickerProvider.notifier).ticksIn(place)
        : null;
    final index = await remove(place);
    return () async {
      await add(place, at: index);
      if (ticked == null || !_ref.read(musicFolderPickerProvider.exists)) return;
      _ref.read(musicFolderPickerProvider.notifier).restoreTicks(place, ticked);
    };
  }

  /// The folders of the places as they are now.
  Future<List<MusicFolder>> _changed() async {
    final folders = await _foldersOfPlaces();
    final addedPlaces = await _places.added();
    final removedDefaults = await _places.removedDefaults();
    _ref.invalidate(looksOnlyInMusicAndDownloadProvider);
    final ticked = await _ref.read(musicFolderChoicesProvider).tickedPaths(folders);
    final isChosen = ticked != null;
    if (_ref.read(musicFolderPickerProvider.exists)) {
      _ref
          .read(musicFolderPickerProvider.notifier)
          .showPlaces(
            folders: folders,
            addedPlaces: addedPlaces,
            removedDefaults: removedDefaults,
            isRescanned: isChosen,
            untickedPaths: ticked != null
                ? {for (final folder in folders) folder.path}.difference(ticked)
                : const {},
          );
    }
    if (isChosen) unawaited(_ref.read(libraryScanProvider.notifier).scanAfterChange());
    return folders;
  }
}

enum PlacePickOutcome {
  cancelled,
  notSupported,
  alreadyListed,
  added,

  /// A removed Music or Download is a place again.
  broughtBack,
}

/// What adding a place did: [place] is the picked folder (`Podcasts/`) and [songCount] the songs
/// found in it (only for [PlacePickOutcome.added] and [PlacePickOutcome.alreadyListed]). For
/// [PlacePickOutcome.broughtBack], [place] is the default place as listed (`Music/`).
class PlacePick {
  const PlacePick(this.outcome, {this.place, this.songCount = 0});

  final PlacePickOutcome outcome;
  final String? place;
  final int songCount;
}
