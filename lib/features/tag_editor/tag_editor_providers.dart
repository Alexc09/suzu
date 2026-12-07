import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/backup/backup_providers.dart';
import '../../data/providers.dart';
import '../../platform/artwork_cache.dart';
import '../../platform/providers.dart';
import 'tag_edit_plan.dart';
import 'tag_editor_seams.dart';
import 'tag_save_service.dart';

final tagSaveServiceProvider = Provider<TagSaveService>(
  (ref) => TagSaveService(
    files: ref.watch(tagEditorServiceProvider),
    backupFolder: ref.watch(backupFolderProvider),
    library: ref.watch(libraryRepositoryProvider),
    clock: ref.watch(clockProvider),
    runInBackground: ref.watch(backupBackgroundRunnerProvider),
    releaseSongs: ref.watch(tagEditorSeamsProvider).releaseSongs,
    reloadSongs: ref.watch(tagEditorSeamsProvider).reloadSongs,
  ),
);

/// The old values of the last save, for its Undo. App-wide, so the snackbar's Undo works after
/// the editor closed. Undo after a partial save puts back only the songs that were saved.
class TagUndoStore extends Notifier<List<SongTagChange>> {
  @override
  List<SongTagChange> build() => const [];

  void remember(List<SongTagChange> undo) => state = List.unmodifiable(undo);

  /// Writes the old values back through the same safe save. Null when there was nothing to
  /// undo (already undone).
  Future<TagSaveOutcome?> undo() async {
    final changes = state;
    if (changes.isEmpty) return null;
    state = const [];
    final outcome = await ref.read(tagSaveServiceProvider).save(changes);
    if (changes.any((change) => change.newPictures != null)) forgetCachedCovers(ref);
    return outcome;
  }
}

/// After a cover change the shared cover cache still holds the old pictures: forget them, so
/// every screen loads the covers again.
void forgetCachedCovers(Ref ref) {
  ref.read(artworkCacheProvider).clear();
  ref.invalidate(artworkProvider);
}

final tagUndoProvider = NotifierProvider<TagUndoStore, List<SongTagChange>>(TagUndoStore.new);
