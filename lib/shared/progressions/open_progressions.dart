import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/sheet_message.dart';
import '../../data/chords/own_progression.dart';
import '../../data/chords/own_progressions_repository.dart';
import 'chord_progressions_page.dart';
import 'own_progression_editor_page.dart';

/// Opens the page "Chord progressions": all that Suzu knows, and the user's own. Over a sheet too, which is
/// there again after Back.
Future<void> openChordProgressions(BuildContext context) => Navigator.of(
  context,
  rootNavigator: true,
).push(MaterialPageRoute<void>(builder: (_) => const ChordProgressionsPage()));

/// Opens the page with the songs of the chord progression with this id (`KnownProgression.name`). The Library
/// has that page, so the app fills this in; null (tests, previews): the cards can't be tapped.
final openProgressionSongsProvider = Provider<void Function(BuildContext context, String id)?>(
  (ref) => null,
);

/// Opens the sheet "Analyse chords for all songs". Settings has it, so the app fills this in; null (tests,
/// previews): no row leads to it.
final openAllChordsSheetProvider = Provider<void Function(BuildContext context, WidgetRef ref)?>(
  (ref) => null,
);

/// Opens "New progression", or "Edit progression" for [edited]. When it closes, says what happened, with
/// Undo after a delete.
Future<void> openOwnProgressionEditor(BuildContext context, {OwnProgression? edited}) async {
  final repository = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(ownProgressionsRepositoryProvider);
  final result = await Navigator.of(context, rootNavigator: true).push<OwnProgressionResult>(
    MaterialPageRoute(builder: (_) => OwnProgressionEditorPage(edited: edited)),
  );
  if (result == null || !context.mounted) return;
  final l10n = AppLocalizations.of(context);
  switch (result.outcome) {
    case OwnProgressionOutcome.saved:
      _showMessage(
        context,
        edited == null
            ? l10n.ownProgressionSaved(result.name)
            : l10n.ownProgressionChanged(result.name),
      );
    case OwnProgressionOutcome.deleted:
      _showMessage(
        context,
        l10n.ownProgressionDeleted(result.name),
        onUndo: () => unawaited(repository.putBack(edited!)),
      );
  }
}

/// On the page, or over the sheet that [context] is in: the page's own message would lie under it.
void _showMessage(BuildContext context, String message, {VoidCallback? onUndo}) {
  final route = ModalRoute.of(context);
  if (SheetMessageScope.maybeOf(context) != null || route is! PopupRoute) {
    showSnackBarOverSheet(context, message: message, onUndo: onUndo);
    return;
  }
  final page = ScaffoldMessenger.of(context);
  final overSheet = SheetMessage()
    ..show(
      context,
      message: message,
      actionLabel: onUndo == null ? null : AppLocalizations.of(context).undo,
      onAction: onUndo,
    );
  unawaited(route.popped.then((_) => overSheet.moveToPage(page)));
}
