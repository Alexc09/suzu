import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/unticked_folders_store.dart';
import 'package:music_player/platform/models.dart';

final musicFolderChoicesProvider = Provider<MusicFolderChoices>(
  (ref) => MusicFolderChoices(
    ref.watch(libraryRepositoryProvider),
    ref.watch(untickedFoldersStoreProvider),
  ),
);

/// Which music folders count as ticked (user decision, 2026-12-06): every folder except those
/// the user unticked, so a new folder in Music is ticked by default. The unticked folders are
/// saved; the ticked ones are saved too (the `music_folders` table) for older saved choices.
class MusicFolderChoices {
  MusicFolderChoices(this._repository, this._unticked);

  final LibraryRepository _repository;
  final UntickedFoldersStore _unticked;

  /// The [listed] folders' paths that count as ticked, or null when the user never chose
  /// (first start).
  ///
  /// A choice saved by an older version holds only the ticked folders. The first time it is
  /// read, every listed folder that is not ticked is saved as unticked by the user, so nothing
  /// the user ticked or unticked changes; only folders that appear later start ticked.
  Future<Set<String>?> tickedPaths(List<MusicFolder> listed) async {
    final listedPaths = {for (final folder in listed) folder.path};
    var unticked = await _unticked.read();
    if (unticked == null) {
      final ticked = {for (final folder in await _repository.pickedFolders()) folder.path};
      if (ticked.isEmpty) return null;
      // An empty list (storage not ready) would forget every untick; wait for a real one.
      if (listedPaths.isEmpty) return const {};
      unticked = listedPaths.difference(ticked);
      await _unticked.write(unticked);
    }
    return listedPaths.difference(unticked);
  }

  /// The unticked folders' paths, also of those not listed now, or null when the user never chose
  /// (first start). Empty for a choice of an older version that [tickedPaths] has not read yet; the
  /// scan at the app's start reads it.
  Future<Set<String>?> untickedPaths() async {
    final unticked = await _unticked.read();
    if (unticked != null) return unticked;
    return (await _repository.pickedFolders()).isEmpty ? null : const {};
  }

  /// Saves the checklist: [tickedPaths] of the [listed] folders are ticked, the rest unticked.
  /// Unticked folders that are not listed now (an SD card taken out) stay unticked.
  Future<void> save(List<MusicFolder> listed, Set<String> tickedPaths) async {
    final listedPaths = {for (final folder in listed) folder.path};
    final earlier = await _unticked.read() ?? const {};
    await _unticked.write({
      ...earlier.difference(listedPaths),
      ...listedPaths.difference(tickedPaths),
    });
    await _repository.setPickedFolders([
      for (final folder in listed)
        if (tickedPaths.contains(folder.path))
          PickedFolder(path: folder.path, relativePath: folder.relativePath),
    ]);
  }
}
