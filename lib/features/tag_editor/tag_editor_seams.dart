import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the tag editor asks other parts of the app to do. Features never import each other, so
/// the app fills this in at start (Settings › Backup's folder picker). The default does
/// nothing, so the editor works alone in tests.
class TagEditorSeams {
  const TagEditorSeams({this.chooseBackupFolder = _noFolderPicker});

  /// Shows the backup folder picker. True when a folder was picked.
  final Future<bool> Function() chooseBackupFolder;
}

Future<bool> _noFolderPicker() async => false;

final tagEditorSeamsProvider = Provider<TagEditorSeams>((ref) => const TagEditorSeams());
