import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the tag editor asks other parts of the app to do. Features never import each other, so
/// the app fills this in at start (Settings › Backup's folder picker, the player). The default does
/// nothing, so the editor works alone in tests.
class TagEditorSeams {
  const TagEditorSeams({this.chooseBackupFolder = _noFolderPicker, this.showNewTags = _noPlayer});

  /// Shows the backup folder picker. True when a folder was picked.
  final Future<bool> Function() chooseBackupFolder;

  /// After a save: songs of these in the queue get their new title and artist (notification, lock
  /// screen, car). Kotlin keeps the player off a file while it is written.
  final Future<void> Function(Set<int> songIds) showNewTags;
}

Future<bool> _noFolderPicker() async => false;

Future<void> _noPlayer(Set<int> songIds) async {
  // No player wired in (tests, previews).
}

final tagEditorSeamsProvider = Provider<TagEditorSeams>((ref) => const TagEditorSeams());
