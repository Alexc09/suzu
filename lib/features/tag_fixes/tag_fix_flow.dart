import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/core/widgets/sheet_message.dart';
import 'package:music_player/data/database/enums.dart';

import '../../core/widgets/save_or_tell.dart';
import 'fix_similar_data.dart';
import 'fix_similar_sheet.dart';
import 'tag_fix_actions.dart';
import 'tag_fix_wording.dart';
import 'wrong_tag_sheet.dart';

/// "Wrong tag?" for [field] of [songId] (spec §4.12), shown inside the Song info sheet instead of
/// Song info. [onClose] goes back to Song info: the back arrow, or a pick, which is then saved.
/// [sheetContext] is the sheet's own context, which stays when the view goes.
///
/// This is the seam Song info uses: `lib/app` passes this function to Now
/// playing, because features never import each other.
Widget wrongTagView(
  BuildContext sheetContext, {
  required int songId,
  required LabelField field,
  required VoidCallback onClose,
}) => WrongTagSheet(
  songId: songId,
  field: field,
  onBack: onClose,
  onPick: (pick) {
    onClose();
    unawaited(_saveTagFix(sheetContext, songId, pick));
  },
);

/// Saves [pick] with a snackbar and Undo, then offers "Fix similar songs too?" when the fix
/// removed a wrong tag (§4.13, §6.9).
Future<void> _saveTagFix(BuildContext context, int songId, WrongTagPick pick) async {
  final actions = ProviderScope.containerOf(context, listen: false).read(tagFixActionsProvider);
  final l10n = AppLocalizations.of(context);
  final (:choice, :before) = pick;
  final undo = await saveOrTell(context, () => actions.apply(songId, choice));
  if (undo == null || !context.mounted) return;
  showSnackBarOverSheet(
    context,
    message: fixDoneText(l10n, choice, hadLanguage: before.shownLanguageCode != null),
    onUndo: undo,
  );

  final similar = await actions.similarSongs(songId, choice);
  if (similar.isEmpty || !context.mounted) return;
  final ticked = await showAppBottomSheet<List<int>>(
    context: context,
    builder: (_) => FixSimilarSheet(
      request: SimilarFixRequest(
        fixedSongId: songId,
        choice: choice,
        songIds: similar,
        aiLanguageCode: before.aiLanguageCode,
        aiTopStyle: before.styleGuesses.firstOrNull?.label,
      ),
    ),
  );
  if (ticked == null || ticked.isEmpty) return; // "Not now" or "Fix none".
  if (!context.mounted) return;
  final undoAll = await saveOrTell(context, () => actions.applyToAll(ticked, choice));
  if (undoAll != null && context.mounted) {
    showSnackBarOverSheet(context, message: l10n.tagFixFixedMore(ticked.length), onUndo: undoAll);
  }
}

/// "Undo" on a fixed Song info row (Style, Voice, Language, Tempo,
/// Key): the AI's guess shows again, with "Back to the AI’s guess" and Undo,
/// which brings the fix back. This is the seam Song info uses; `lib/app` passes
/// it to Now playing.
Future<void> backToTagAiGuess(
  BuildContext context, {
  required int songId,
  required LabelField field,
}) async {
  final actions = ProviderScope.containerOf(context, listen: false).read(tagFixActionsProvider);
  final l10n = AppLocalizations.of(context);
  final saved = await saveOrTell(
    context,
    () async => (undo: await actions.backToAiGuess(songId, field)),
  );
  final undo = saved?.undo;
  if (undo == null || !context.mounted) return;
  // "Mix or one piece?" was the app's rule's guess, not the AI's (design §1k).
  final message = field == LabelField.longFile ? l10n.tagFixBackToApp : l10n.tagFixBackToAi;
  showSnackBarOverSheet(context, message: message, onUndo: undo);
}
