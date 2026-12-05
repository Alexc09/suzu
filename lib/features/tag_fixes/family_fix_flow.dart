import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';
import 'package:music_player/data/database/enums.dart';

import 'family_fix.dart';
import 'family_fix_actions.dart';
import 'wrong_family_sheet.dart';

/// Opens "Wrong sound tag?" or "Wrong instrument?" for [songId] over the
/// current screen and saves the pick with a snackbar and Undo. [tappedTag]
/// is the tag chip the user tapped, listed first. Returns when the user is
/// back on the screen that opened it.
///
/// This is the seam Song info uses: `lib/app` passes it to Now playing,
/// because features never import each other.
Future<void> showWrongFamilySheet(
  BuildContext context, {
  required int songId,
  required TagFamily family,
  String? tappedTag,
}) async {
  final actions = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(familyFixActionsProvider);
  final l10n = AppLocalizations.of(context);
  final picked = await showAppBottomSheet<FamilySheetPick>(
    context: context,
    builder: (_) => WrongFamilySheet(
      songId: songId,
      family: family,
      tappedTag: tappedTag,
      onBackToAiGuess: () =>
          backToFamilyAiGuess(context, songId: songId, family: family),
    ),
  );
  if (picked == null) return; // Closed without a pick: back to Song info.
  final tagsAfter = tagsAfterPick(picked.tagsBefore, picked.pick);
  final undo = await actions.apply(songId, family, tagsAfter);
  if (!context.mounted) return;
  showAppSnackBar(
    context,
    message: familyFixDoneText(l10n, family, tagsAfter),
    onUndo: undo,
  );
}

/// "Undo" on a "Fixed by you" mark of a Sound or Instruments row: the AI's
/// tags show again, with a snackbar whose Undo puts the fix back.
Future<void> backToFamilyAiGuess(
  BuildContext context, {
  required int songId,
  required TagFamily family,
}) async {
  final actions = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(familyFixActionsProvider);
  final l10n = AppLocalizations.of(context);
  final undo = await actions.backToAiGuess(songId, family);
  if (context.mounted) {
    showAppSnackBar(context, message: l10n.tagFixBackToAi, onUndo: undo);
  }
}
