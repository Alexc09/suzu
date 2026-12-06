import 'package:flutter/services.dart' show PlatformException;

import 'song_trash_service.dart';

/// In-memory [SongTrashService] for tests and screen work: a set of trashed media store ids.
/// [allowPrompt] false acts like a user who says no to Android's prompt.
class FakeSongTrashService implements SongTrashService {
  FakeSongTrashService({this.isSupported = true});

  /// False acts like Android 10, which has no trash.
  bool isSupported;
  bool allowPrompt = true;
  final Set<int> trashed = {};

  /// What [mediaManagementAccess] reports; change it to act like the user coming back from
  /// Android's settings.
  MediaManagementAccess access = MediaManagementAccess.off;

  /// False acts like a phone with no settings page to open.
  bool canOpenSettings = true;

  /// How many times a settings page was opened.
  int settingsOpenCount = 0;

  /// Every call, in order: (ids, true = to the trash).
  final List<(List<int>, bool)> calls = [];

  @override
  Future<SongTrashOutcome> moveToTrash(List<int> mediaStoreIds) async =>
      _set(mediaStoreIds, toTrash: true);

  @override
  Future<SongTrashOutcome> restoreFromTrash(List<int> mediaStoreIds) async =>
      _set(mediaStoreIds, toTrash: false);

  @override
  Future<MediaManagementAccess> mediaManagementAccess() async => access;

  @override
  Future<void> openMediaManagementSettings() async {
    if (!canOpenSettings) throw PlatformException(code: 'error', message: 'No settings page');
    settingsOpenCount++;
  }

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
