import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/shuffle/list_source.dart';
import '../../../core/widgets/undo_snackbar.dart';
import '../../../data/providers.dart';
import '../../../data/smart_playlist_providers.dart';
import '../playlist_routes.dart';
import '../undo_name.dart';
import 'smart_builder_page.dart';

/// Pushes a smart playlist's song page in the current tab.
void openSmartPlaylistPage(BuildContext context, int playlistId) =>
    _pushSmartPlaylistPage(Navigator.of(context), playlistId);

void _pushSmartPlaylistPage(NavigatorState navigator, int playlistId) =>
    navigator.push(playlistRoute((source: ListSource.smartPlaylist, id: playlistId)));

/// How the rule builder page closed.
sealed class SmartBuilderOutcome {
  const SmartBuilderOutcome();
}

/// Saved; [before] is the playlist before an edit (null for a new one), [songCount] the songs
/// it matched when saved.
class SmartBuilderSaved extends SmartBuilderOutcome {
  const SmartBuilderSaved({
    required this.id,
    required this.name,
    required this.songCount,
    this.before,
  });
  final int id;
  final String name;
  final int songCount;
  final SmartPlaylist? before;
}

/// Deleted from the builder; [playlist] is as it was (for Undo).
class SmartBuilderDeleted extends SmartBuilderOutcome {
  const SmartBuilderDeleted(this.playlist);
  final SmartPlaylist playlist;
}

/// Opens the rule builder: a new smart playlist when [playlistId] is null, else its rules (with
/// the name selected when [focusName], for Rename). When it closes, says what happened with
/// Undo or Open (design `save()` and `remove()`). A song page of a deleted playlist leaves by
/// itself.
Future<void> openSmartBuilder(
  BuildContext context,
  WidgetRef ref, {
  int? playlistId,
  bool focusName = false,
}) async {
  final repository = ref.read(smartPlaylistRepositoryProvider);
  // A song page opening the builder may be gone when it closes (its playlist was deleted), so
  // the message goes through the navigator, which stays.
  final navigator = Navigator.of(context);
  final hostContext = navigator.context;
  // The builder is a full page over the tab bar and mini player (design `.opage`), so it opens
  // on the root navigator; Open still pushes the song page in the tab (design review B01).
  final outcome = await Navigator.of(context, rootNavigator: true).push<SmartBuilderOutcome>(
    MaterialPageRoute(
      builder: (_) => SmartBuilderPage(playlistId: playlistId, focusName: focusName),
    ),
  );
  if (outcome == null || !hostContext.mounted) return;
  final l10n = AppLocalizations.of(hostContext);
  switch (outcome) {
    case SmartBuilderSaved(before: null):
      showAppSnackBar(
        hostContext,
        message: l10n.smartSavedNew(outcome.name, outcome.songCount),

        action: (
          label: l10n.smartOpen,
          onPressed: () => _pushSmartPlaylistPage(navigator, outcome.id),
        ),
      );
    case SmartBuilderSaved(:final before?):
      showAppSnackBar(
        hostContext,
        message: l10n.smartSaved(outcome.name),
        onUndo: () =>
            undoUnlessNameTaken(hostContext, before.name, () => repository.undoEdit(before)),
      );
    case SmartBuilderDeleted(:final playlist):
      showSmartDeletedSnackBar(hostContext, repository, playlist);
  }
}

/// "Deleted “Quiet focus”" with Undo.
void showSmartDeletedSnackBar(
  BuildContext context,
  SmartPlaylistRepository repository,
  SmartPlaylist playlist,
) => showAppSnackBar(
  context,
  message: AppLocalizations.of(context).playlistsDeleted(playlist.name),
  onUndo: () => repository.restore(playlist),
);
