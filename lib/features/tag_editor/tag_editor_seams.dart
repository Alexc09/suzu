import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the tag editor asks other parts of the app to do. Features never import each other, so
/// the app fills this in at start (Settings › Backup's folder picker, the player). The default does
/// nothing, so the editor works alone in tests.
class TagEditorSeams {
  const TagEditorSeams({
    this.chooseBackupFolder = _noFolderPicker,
    this.releaseSongs = _noPlayer,
    this.reloadSongs = _noPlayer,
  });

  /// Shows the backup folder picker. True when a folder was picked.
  final Future<bool> Function() chooseBackupFolder;

  /// Before the files change: the player lets go of these songs if it is playing one.
  final Future<void> Function(Set<int> songIds) releaseSongs;

  /// After: a player still on one of these songs reads its new file.
  final Future<void> Function(Set<int> songIds) reloadSongs;
}

Future<bool> _noFolderPicker() async => false;

Future<void> _noPlayer(Set<int> songIds) async {
  // No player wired in (tests, previews).
}

final tagEditorSeamsProvider = Provider<TagEditorSeams>((ref) => const TagEditorSeams());
