import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/backup/backup_providers.dart';
import '../../data/providers.dart';
import '../../platform/providers.dart';
import 'tag_edit_plan.dart';
import 'tag_save_service.dart';

final tagSaveServiceProvider = Provider<TagSaveService>(
  (ref) => TagSaveService(
    files: ref.watch(tagEditorServiceProvider),
    backupFolder: ref.watch(backupFolderProvider),
    library: ref.watch(libraryRepositoryProvider),
    clock: ref.watch(clockProvider),
    runInBackground: ref.watch(backupBackgroundRunnerProvider),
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
    return ref.read(tagSaveServiceProvider).save(changes);
  }
}

final tagUndoProvider = NotifierProvider<TagUndoStore, List<SongTagChange>>(TagUndoStore.new);
