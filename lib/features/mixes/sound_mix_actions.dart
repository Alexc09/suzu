import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/current_then_changes.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../platform/models.dart';
import '../../platform/providers.dart';
import 'mixes_host.dart';

/// The player's state, for the "now playing" mark in song rows.
final mixesPlayerStateProvider = StreamProvider.autoDispose<PlayerState>((ref) {
  final player = ref.read(playerServiceProvider);
  return currentThenChanges(() => player.state, player.states);
});

/// Song ⋮ › Play next / Add to end of queue on a mix page, with the snackbar and Undo
/// (spec §6.10). Play next names the song, as everywhere (user, 2026-12-06; review R3-B02).
Future<void> queueSongFromMix(
  BuildContext context,
  WidgetRef ref, {
  required int songId,
  required String songTitle,
  required bool playsNext,
}) async {
  final l10n = AppLocalizations.of(context);
  final host = ref.read(mixesHostProvider);
  try {
    final undo = playsNext ? await host.playNext(songId) : await host.addToEnd(songId);
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      message: playsNext ? l10n.queuePlaysNext(songTitle) : l10n.mixesAddedToEnd,
      onUndo: undo,
    );
  } catch (error) {
    if (!host.isSongPlayingError(error)) rethrow;
    if (context.mounted) {
      showAppSnackBar(context, message: l10n.mixesSongIsPlaying);
    }
  }
}
