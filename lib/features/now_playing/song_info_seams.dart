import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/enums.dart';

/// What Song info needs from the tag-fix and tag-editor features, filled in
/// by the app (features never import each other). A null callback hides its
/// button.
@immutable
class SongInfoSeams {
  const SongInfoSeams({this.undoTagFix, this.editTags});

  /// "Undo" on a fixed Style, Voice, Language, Tempo, Key or Mood row: back
  /// to the AI's guess for [field], with the "Back to the AI’s guess" snackbar.
  final void Function(BuildContext context, int songId, LabelField field)? undoTagFix;

  /// "Edit tags": opens the tag editor for the song.
  final void Function(BuildContext context, int songId)? editTags;
}

final songInfoSeamsProvider = Provider<SongInfoSeams>((ref) => const SongInfoSeams());
