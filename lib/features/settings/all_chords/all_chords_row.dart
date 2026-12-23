import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/chords_icon.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/settings_group.dart';
import '../../../core/widgets/undo_snackbar.dart';
import '../../../data/config/tuning.dart';
import '../../../data/library_chords/library_chords_controller.dart';
import '../../../data/library_chords/library_chords_plan.dart';
import '../../../data/providers.dart';
import '../../../data/queries/library_chords_queries.dart';
import '../../../platform/library_chords_service.dart';
import 'all_chords_sheet.dart';
import 'all_chords_words.dart';

/// Settings › AI features › "Analyse chords for all songs": opens its sheet, and shows how far the run
/// is, with Stop.
class AllChordsRow extends ConsumerWidget {
  const AllChordsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tuning = ref.watch(tuningProvider).libraryChords;
    final run = ref.watch(libraryChordsProvider);
    final songs = ref.watch(songsWithChordModelsProvider).value;
    if (run.hasSongsLeft) {
      return OptionRow(
        tileChild: const ChordsIcon(),
        title: l10n.allChordsRunning,
        subtitle: _progress(l10n, run, songs, tuning),
        below: LinearProgressIndicator(value: run.doneCount / run.totalCount),
        trailing: PillButton(
          label: l10n.allChordsStop,
          style: PillButtonStyle.tonal,
          isSmall: true,
          onPressed: () => unawaited(_stop(context, ref)),
        ),
      );
    }
    final hasNoSongs = songs != null && songs.isEmpty;
    final plan = libraryChordsPlanOf(
      songs ?? const [],
      null,
      tuning: tuning,
      givenUpIds: {...run.givenUpIds, ...run.failedIds},
    );
    // The last chords may still be on their way into the database.
    final isDone = plan.songs.isEmpty || (run.isFinished && run.waitingResultCount > 0);
    return OptionRow(
      tileChild: const ChordsIcon(),
      title: l10n.allChordsTitle,
      subtitle: songs == null
          ? null
          : hasNoSongs
          ? l10n.allChordsNoSongs
          : isDone
          ? [
              plan.tooLongCount == 0
                  ? l10n.allChordsEverySong
                  : l10n.allChordsEverySongExcept(
                      plan.tooLongCount,
                      allChordsLongest(l10n, tuning.longestSongMinutes),
                    ),
              if (plan.unreadableCount > 0) l10n.allChordsFailed(plan.unreadableCount),
            ].join('\n')
          : l10n.allChordsWithout(plan.songs.length),
      trailing: isDone && !hasNoSongs && songs != null
          ? Icon(AppIcons.check, color: context.colors.primary)
          : null,
      onTap: songs == null || hasNoSongs ? null : () => unawaited(showAllChordsSheet(context, ref)),
    );
  }

  /// "120 of 580 songs · Fast · about 1 h 10 min left", and why it waits.
  static String _progress(
    AppLocalizations l10n,
    LibraryChordsStatus run,
    List<SongWithChordModels>? songs,
    LibraryChordsTuning tuning,
  ) {
    final waitsFor = switch (run.activity) {
      LibraryChordsActivity.waitingForCharging => l10n.analysisWaitingForCharging,
      LibraryChordsActivity.waitingForSongAnalysis => l10n.allChordsAfterAnalysis,
      LibraryChordsActivity.idle || LibraryChordsActivity.running => null,
    };
    final counts = l10n.allChordsProgress(run.doneCount, run.totalCount);
    final name = chordModelName(l10n, run.model);
    if (waitsFor != null) return '$counts · $name\n$waitsFor';
    if (songs == null) return '$counts · $name';
    final left = libraryChordsPlanOf(
      songs,
      run.model,
      tuning: tuning,
      givenUpIds: {...run.givenUpIds, ...run.failedIds},
    ).songs;
    final minutes = libraryChordsMinutes(
      left,
      run.model,
      tuning: tuning,
      workPerMusic: run.workPerMusic,
    );
    final time = minutes == 0
        ? l10n.allChordsTimeLeftUnderAMinute
        : l10n.allChordsTimeLeft(allChordsTime(l10n, minutes));
    return '$counts · $name · $time';
  }

  static Future<void> _stop(BuildContext context, WidgetRef ref) async {
    final run = ref.read(libraryChordsProvider);
    await ref.read(libraryChordsProvider.notifier).stop();
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      message: AppLocalizations.of(context).allChordsStopped(run.analysedCount),
    );
  }
}
