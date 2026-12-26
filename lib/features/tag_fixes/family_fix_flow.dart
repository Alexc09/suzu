import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/widgets/sheet_message.dart';
import 'package:music_player/data/database/enums.dart';

import '../../core/widgets/save_or_tell.dart';
import 'family_fix.dart';
import 'family_fix_actions.dart';
import 'wrong_family_sheet.dart';
import 'wrong_mood_view.dart';

/// "Wrong mood?" or "Wrong instrument?" for [songId], shown inside the Song info sheet instead of
/// Song info. [onClose] goes back to Song info: the back arrow, or a pick, which is then saved
/// with a snackbar and Undo. [sheetContext] is the sheet's own context, which stays when the view
/// goes. [tappedTag] is the instrument chip the user tapped, listed first.
///
/// This is the seam Song info uses: `lib/app` passes it to Now playing,
/// because features never import each other.
Widget wrongFamilyTagView(
  BuildContext sheetContext, {
  required int songId,
  required TagFamily family,
  required VoidCallback onClose,
  String? tappedTag,
}) => switch (family) {
  TagFamily.mood => WrongMoodView(
    songId: songId,
    onBack: onClose,
    onSave: (picked) {
      onClose();
      unawaited(_saveMoods(sheetContext, songId, picked));
    },
  ),
  TagFamily.instrument => WrongFamilySheet(
    songId: songId,
    tappedTag: tappedTag,
    onBack: onClose,
    onPick: (picked) {
      onClose();
      unawaited(_saveInstruments(sheetContext, songId, picked));
    },
  ),
};

Future<void> _saveMoods(BuildContext context, int songId, MoodSheetPick picked) async {
  final (:moods, :aiMoods) = picked;
  final actions = ProviderScope.containerOf(context, listen: false).read(familyFixActionsProvider);
  final l10n = AppLocalizations.of(context);
  final undo = await saveOrTell(
    context,
    () => actions.apply(songId, TagFamily.mood, moods, aiTags: aiMoods),
  );
  if (undo != null && context.mounted) {
    showSnackBarOverSheet(context, message: moodFixDoneText(l10n, moods), onUndo: undo);
  }
}

Future<void> _saveInstruments(BuildContext context, int songId, FamilySheetPick picked) async {
  const family = TagFamily.instrument;
  final actions = ProviderScope.containerOf(context, listen: false).read(familyFixActionsProvider);
  final l10n = AppLocalizations.of(context);
  final undo = await saveOrTell(
    context,
    () => actions.apply(songId, family, tagsAfterPick(picked.tagsBefore, picked.pick)),
  );
  if (undo != null && context.mounted) {
    showSnackBarOverSheet(
      context,
      message: familyFixDoneText(l10n, family, picked.pick),
      onUndo: undo,
    );
  }
}

/// "Undo" on a "Fixed by you" mark of the Mood or Instruments row: the AI's
/// tags show again, with "Back to the AI’s guess" and Undo, which brings the fix back.
Future<void> backToFamilyAiGuess(
  BuildContext context, {
  required int songId,
  required TagFamily family,
}) async {
  final actions = ProviderScope.containerOf(context, listen: false).read(familyFixActionsProvider);
  final l10n = AppLocalizations.of(context);
  final saved = await saveOrTell(
    context,
    () async => (undo: await actions.backToAiGuess(songId, family)),
  );
  final undo = saved?.undo;
  if (undo == null || !context.mounted) return;
  showSnackBarOverSheet(context, message: l10n.tagFixBackToAi, onUndo: undo);
}
