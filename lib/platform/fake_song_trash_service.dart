import 'song_trash_service.dart';

/// In-memory [SongTrashService] for tests and screen work: a set of trashed media store ids.
/// [allowPrompt] false acts like a user who says no to Android's prompt.
class FakeSongTrashService implements SongTrashService {
  FakeSongTrashService({this.isSupported = true});

  /// False acts like Android 10, which has no trash.
  bool isSupported;
  bool allowPrompt = true;
  final Set<int> trashed = {};

  /// Every call, in order: (ids, true = to the trash).
  final List<(List<int>, bool)> calls = [];

  @override
  Future<SongTrashOutcome> moveToTrash(List<int> mediaStoreIds) async =>
      _set(mediaStoreIds, toTrash: true);

  @override
  Future<SongTrashOutcome> restoreFromTrash(List<int> mediaStoreIds) async =>
      _set(mediaStoreIds, toTrash: false);

  SongTrashOutcome _set(List<int> ids, {required bool toTrash}) {
    calls.add((List.of(ids), toTrash));
    if (!isSupported) return const SongTrashOutcome(changedIds: [], isSupported: false);
    if (allowPrompt) toTrash ? trashed.addAll(ids) : trashed.removeAll(ids);
    return SongTrashOutcome(
      changedIds: [
        for (final id in ids.toSet())
          if (trashed.contains(id) == toTrash) id,
      ],
    );
  }
}
