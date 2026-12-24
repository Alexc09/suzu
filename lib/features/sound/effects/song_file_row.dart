import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/song_file/song_file_seam.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/action_rows.dart';
import '../../../data/sound/effects_controller.dart';
import 'song_file_job_line.dart';

/// "Save as a song file" under the bar of EQ & FX, for [songId] or else the song that plays.
/// Hidden while there is neither. While a song file is made, of whichever song, its progress shows
/// in place of it.
/// Faded, with the reason, while the file would sound the same as the song. The equalizer alone does
/// not count: it is added to a file only if the user asks for it.
class SongFileRow extends ConsumerWidget {
  const SongFileRow({super.key, this.songId});

  final int? songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = ref.watch(openSongFileProvider);
    if (open == null) return const SizedBox.shrink();
    if (ref.watch(songFileJobProvider) case final job?) {
      return SongFileJobLine(job: job, onCancel: ref.watch(cancelSongFileProvider));
    }
    final songId = this.songId ?? ref.watch(songFileRowSongProvider);
    if (songId == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final isAnySet = ref.watch(effectsSummaryProvider.select((summary) => summary.isAnySet));
    final isHeard = ref.watch(isSoundChangedProvider);
    return ActionRows(
      bottom: AppSpacing.md,
      children: [
        ActionRowButton(
          icon: AppIcons.audioFile,
          title: l10n.songFileTitle,
          subtitle: isHeard
              ? l10n.songFileRowNote
              : isAnySet
              ? l10n.songFileRowEffectsOff
              : l10n.songFileRowNothingSet,
          onTap: isHeard ? () => _open(context, open, songId) : null,
        ),
      ],
    );
  }

  /// In place of EQ & FX, so its messages show on the page.
  void _open(BuildContext context, OpenSongFile open, int songId) {
    final navigator = Navigator.of(context)..pop();
    open(navigator.context, songId);
  }
}
