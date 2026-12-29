import 'package:flutter/material.dart';

import '../../../core/clock.dart';
import '../../../core/format/artist_name.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/bottom_sheet_frame.dart';
import '../../../core/widgets/chords_icon.dart';
import '../../../core/widgets/action_rows.dart';
import '../../../core/widgets/option_rows.dart';
import '../../../core/widgets/own_route.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/sheet_lock.dart';
import '../../../core/widgets/whole_words.dart';
import '../../../data/backup/backup_document.dart';
import '../../../data/backup/backup_file_exception.dart';
import '../../../data/backup/backup_service.dart';
import '../../../data/backup/song_restore_result.dart';
import 'backup_widgets.dart';
import 'backup_wording.dart';
import 'song_restore_widgets.dart';

/// Design `.im-missing .srow`.
const double _missingSongRowHeight = 56;

/// The sheets of Restore from backup (design `openRestoreSheet`, `wrong`, `result`).

/// "Restore this backup?": what it holds, the warning, Cancel and Restore. Restore runs
/// [onRestore] with the button showing "Restoring…", and can't be closed until that ends. The
/// caller keeps [onRestore]'s outcome.
///
/// For a file with only results from the computer it is "Add results from your computer?", with
/// Add and "Adding…", and says that nothing else changes.
class RestoreConfirmSheet extends StatefulWidget {
  const RestoreConfirmSheet({
    super.key,
    required this.document,
    required this.fileName,
    required this.madeAt,
    required this.clock,
    required this.onRestore,
    this.songs,
  });

  final BackupDocument document;
  final String fileName;
  final DateTime madeAt;
  final Clock clock;
  final Future<void> Function() onRestore;

  /// When the backup has songs in it.
  final PickedRestoreWithSongs? songs;

  @override
  State<RestoreConfirmSheet> createState() => _RestoreConfirmSheetState();
}

class _RestoreConfirmSheetState extends State<RestoreConfirmSheet> {
  bool _isRestoring = false;

  Future<void> _restore() async {
    setState(() => _isRestoring = true);
    try {
      await widget.onRestore();
    } finally {
      // Now playing may have opened above it, from the notification.
      if (mounted) takeOutOwnRoute<void>(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isResults = widget.document.holdsOnlyResults;
    return SheetLock(
      isLocked: _isRestoring,
      child: BottomSheetFrame(
        title: isResults ? l10n.backupResultsConfirmTitle : l10n.backupRestoreConfirmTitle,
        subtitle: l10n.backupRestoreFileLine(
          backupWhen(context, widget.madeAt, widget.clock.now()),
          widget.fileName,
        ),
        footer: SheetActions(
          gap: AppSpacing.md,
          children: [
            PillButton(
              label: l10n.backupCancel,
              style: PillButtonStyle.tonal,
              onPressed: _isRestoring ? null : () => Navigator.of(context).pop(),
            ),
            PillButton(
              label: switch ((isResults, _isRestoring)) {
                (true, true) => l10n.backupResultsAdding,
                (true, false) => l10n.backupResultsAddAction,
                (false, true) => l10n.backupRestoring,
                (false, false) => l10n.backupRestoreAction,
              },
              icon: _isRestoring
                  ? null
                  : isResults
                  ? AppIcons.add
                  : AppIcons.settingsBackupRestore,
              onPressed: _isRestoring ? null : _restore,
            ),
          ],
        ),
        child: isResults
            ? _ResultsQuestion(widget.document)
            : _BackupQuestion(widget.document, songs: widget.songs),
      ),
    );
  }
}

/// "Restore this backup?": what the backup holds, and the warning that it replaces what is here.
class _BackupQuestion extends StatelessWidget {
  const _BackupQuestion(this.document, {this.songs});

  final BackupDocument document;
  final PickedRestoreWithSongs? songs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BackupContentsList(
          playlists: (document.playlists?.length ?? 0) + (document.smartPlaylists?.length ?? 0),
          favourites: document.favourites?.length ?? 0,
          ratings: document.ratings?.length ?? 0,
          tagFixes: document.tagFixCount,
          ownSounds: document.ownSoundCount,
          ownProgressions: document.ownProgressions?.length,
          notes: document.notes?.length,
          analysis: switch (document.analysis) {
            null => null,
            final analysis => (
              value: l10n.backupAnalysisSongs(analysis.songs.length),
              note: l10n.backupAnalysisAddedNote,
            ),
          },
          chords: switch (document.chords) {
            null => null,
            final chords => (
              value: l10n.backupChordsSongs(chords.songs.length),
              note: l10n.backupChordsAddedNote,
            ),
          },
          hasSettings: document.settings != null,
          isInSheet: true,
        ),
        if (songs case final songs?) RestoreSongsCard(songs),
        RestoreWarning(document, hasSongs: songs?.canRestoreSongs ?? false),
      ],
    );
  }
}

/// The amber warning box (design `.stg-warn`): margin 12 16 0, padding 14 16, gap 12, a 22 dp icon.
class RestoreWarning extends StatelessWidget {
  const RestoreWarning(this.document, {super.key, this.hasSongs = false});

  final BackupDocument document;

  /// Songs are added to the phone too.
  final bool hasSongs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final caution = AppColors.of(context);
    // Design `.stg-warn` (tonal-settings.css:54-57): 13/19, bold 650.
    final textStyle = context.appText.note.copyWith(
      color: caution.onCautionContainer,
      height: 19 / 13,
    );
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.listSide, AppSpacing.md, AppSpacing.listSide, 0),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 14),
      decoration: BoxDecoration(color: caution.cautionContainer, borderRadius: AppRadii.cardRadius),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(AppIcons.warning, size: 22, color: caution.onCautionContainer),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: WholeWords(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      // Each of these came later than the next: a backup with notes has own
                      // progressions too, and one with those says something about sounds.
                      text: document.notes != null
                          ? l10n.backupRestoreWarningStrongWithNotes
                          : document.ownProgressions != null
                          ? l10n.backupRestoreWarningStrongWithProgressions
                          : document.ownSoundCount == null
                          ? l10n.backupRestoreWarningStrong
                          : l10n.backupRestoreWarningStrongWithSounds,
                      style: const TextStyle(fontWeight: AppFontWeights.semiBoldPlus),
                    ),
                    TextSpan(
                      text:
                          ' ${hasSongs ? l10n.songRestoreWarningRest : l10n.backupRestoreWarningRest}',
                    ),
                  ],
                ),
                style: textStyle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Add results from your computer?": its rows (design `contentsResults`), and that nothing else
/// changes.
class _ResultsQuestion extends StatelessWidget {
  const _ResultsQuestion(this.document);

  final BackupDocument document;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BackupCountCard(
          isInSheet: true,
          rows: [
            if (document.analysis case final analysis?)
              BackupCountRow(
                icon: AppIcons.autoAwesome,
                label: l10n.backupHoldsAnalysis,
                value: l10n.backupAnalysisSongs(analysis.songs.length),
              ),
            if (document.chords case final chords?)
              BackupCountRow(
                iconWidget: const ChordsIcon(),
                label: l10n.backupHoldsChords,
                value: l10n.backupChordsSongs(chords.songs.length),
              ),
          ],
        ),
        RestorePromiseCard(
          title: l10n.backupResultsPromiseTitle,
          body: l10n.backupResultsPromiseBody,
        ),
      ],
    );
  }
}

/// The plain card with a tick on the page colour (design `stg-promise stg-nochange`).
class RestorePromiseCard extends StatelessWidget {
  const RestorePromiseCard({super.key, required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return BackupCard(
      icon: AppIcons.checkCircle,
      title: title,
      body: body,
      background: colors.surface,
      foreground: colors.onSurface,
      iconColor: colors.primary,
      bodyColor: colors.onSurfaceVariant,
      style: BackupCardStyle.inSheet,
    );
  }
}

/// What the wrong file sheet's buttons do.
enum WrongFileAction { chooseAnother, ok }

/// "This isn’t a backup from this app" / "This backup is damaged" / a newer version, with
/// "Nothing was changed".
class RestoreWrongFileSheet extends StatelessWidget {
  const RestoreWrongFileSheet({super.key, required this.problem, required this.fileName});

  final BackupFileProblem problem;
  final String fileName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (title, body) = switch (problem) {
      BackupFileProblem.notABackup => (
        l10n.backupWrongNotBackupTitle,
        l10n.backupWrongNotBackupBody(fileName),
      ),
      BackupFileProblem.damaged => (
        l10n.backupWrongDamagedTitle,
        l10n.backupWrongDamagedBody(fileName),
      ),
      BackupFileProblem.newerVersion => (
        l10n.backupWrongNewerTitle,
        l10n.backupWrongNewerBody(fileName),
      ),
    };
    return BottomSheetFrame(
      title: title,
      subtitle: body,
      // Design `.stg-full`: the file's name shows whole.
      footer: SheetActions(
        gap: AppSpacing.md,
        children: [
          PillButton(
            label: l10n.backupChooseAnother,
            style: PillButtonStyle.tonal,
            onPressed: () => Navigator.of(context).pop(WrongFileAction.chooseAnother),
          ),
          PillButton(
            label: l10n.backupOk,
            onPressed: () => Navigator.of(context).pop(WrongFileAction.ok),
          ),
        ],
      ),
      child: RestorePromiseCard(
        title: l10n.backupNothingChangedTitle,
        body: l10n.backupNothingChangedBody,
      ),
    );
  }
}

/// What the done sheet's buttons do.
enum RestoreDoneAction { undo, done }

/// "Backup restored": what came back, what was left out (songs not on this phone), Undo
/// restore and Done.
class RestoreDoneSheet extends StatefulWidget {
  const RestoreDoneSheet({
    super.key,
    required this.outcome,
    required this.fileName,
    required this.madeAt,
    required this.clock,
    this.songs,
  });

  final RestoreOutcome outcome;

  /// Null when it is not known any more.
  final String? fileName;

  /// When songs came back too.
  final SongRestoreResult? songs;
  final DateTime madeAt;
  final Clock clock;

  /// Up to this many missing songs all show. A longer list starts with [firstMissingSongs].
  static const int mostMissingSongsShown = 5;
  static const int firstMissingSongs = 3;

  @override
  State<RestoreDoneSheet> createState() => _RestoreDoneSheetState();
}

class _RestoreDoneSheetState extends State<RestoreDoneSheet> {
  bool _isShowingAll = false;

  ({String value, String? note})? _analysisThatCameBack(AppLocalizations l10n) {
    final inBackup = widget.outcome.restored.analysis?.songs.length;
    if (inBackup == null) return null;
    final added = widget.outcome.addedAnalysisMediaStoreIds.length;
    return (
      value: l10n.backupAnalysisSongs(added),
      note: added == 0
          ? l10n.backupAnalysisZeroNote
          : added < inBackup
          ? l10n.backupAnalysisSomeNote
          : null,
    );
  }

  ({String value, String? note})? _chordsThatCameBack(AppLocalizations l10n) {
    final inBackup = widget.outcome.restored.chords?.songs.length;
    if (inBackup == null) return null;
    final added = widget.outcome.addedChordSongs;
    return (
      value: l10n.backupChordsSongs(added),
      note: added == 0
          ? l10n.backupChordsZeroNote
          : added < inBackup
          ? l10n.backupChordsSomeNote
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final restored = widget.outcome.restored;
    final skips = widget.outcome.skips;
    final missing = skips.missingSongs;
    final isShort = missing.length <= RestoreDoneSheet.mostMissingSongsShown;
    final hasShowAll = !isShort && !_isShowingAll;
    final songs = widget.songs;
    final madeAt = backupWhen(context, widget.madeAt, widget.clock.now(), isInSentence: true);
    return BottomSheetFrame(
      title: l10n.backupDoneTitle,
      subtitle: switch (widget.fileName) {
        final fileName? => l10n.backupDoneFrom(madeAt, fileName),
        null => l10n.songRestoreDoneFrom(madeAt),
      },
      footer: SheetActions(
        gap: AppSpacing.md,
        children: [
          PillButton(
            label: l10n.backupUndoRestore,
            icon: AppIcons.undo,
            // Narrower sides, so the words show whole on a 360 wide phone.
            isSmall: true,
            height: AppSizes.pillButtonHeight,
            style: PillButtonStyle.tonal,
            onPressed: () => Navigator.of(context).pop(RestoreDoneAction.undo),
          ),
          PillButton(
            label: l10n.backupDone,
            onPressed: () => Navigator.of(context).pop(RestoreDoneAction.done),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BackupHeader(l10n.backupDoneWhatCameBack),
          BackupContentsList(
            playlists: (restored.playlists?.length ?? 0) + (restored.smartPlaylists?.length ?? 0),
            favourites: widget.outcome.shown.favourites,
            ratings: widget.outcome.shown.ratings,
            tagFixes: widget.outcome.shown.tagFixes,
            ownSounds: restored.ownSoundCount,
            ownProgressions: restored.ownProgressions?.length,
            notes: restored.notes == null ? null : widget.outcome.shown.notes,
            analysis: _analysisThatCameBack(l10n),
            chords: _chordsThatCameBack(l10n),
            hasSettings: restored.settings != null,
            isInSheet: true,
          ),
          if (songs != null) RestoredSongsRow(songs),
          BackupNote(
            songs == null ? l10n.backupDoneMusicNotTouched : l10n.songRestoreFilesNotChanged,
          ),
          if (restored.settings != null) BackupNote(l10n.backupDoneFoldersNotInBackup),
          if (songs != null) RestoredSongsDetails(songs),
          if (missing.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            BackupHeader(l10n.backupMissingHeader),
            // Design `.stg-gone-p`: 14/20, margin 0 24 10.
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, 10),
              child: Text(
                l10n.backupMissingSummary(missing.length),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurface),
              ),
            ),
            BackupCountCard(
              isInSheet: true,
              rows: [
                for (final (icon, label, count) in [
                  (AppIcons.queueMusic, l10n.backupMissingPlaylistSongs, skips.playlistSongs),
                  (AppIcons.favorite, l10n.backupHoldsFavourites, skips.favourites),
                  (AppIcons.star, l10n.backupHoldsRatings, skips.ratings),
                  (AppIcons.stickyNote2, l10n.backupHoldsNotes, skips.notes),
                  (AppIcons.editNote, l10n.backupHoldsTagFixes, skips.tagFixes),
                  (AppIcons.playCircle, l10n.backupMissingPlays, skips.plays),
                ])
                  if (count > 0) BackupCountRow(icon: icon, label: label, value: '$count'),
              ],
            ),
            OptionList(
              bottom: hasShowAll ? ActionRows.gapToCard : AppSpacing.lg,
              children: [
                for (final song
                    in hasShowAll ? missing.take(RestoreDoneSheet.firstMissingSongs) : missing)
                  OptionRow(
                    icon: AppIcons.musicOff,
                    title: l10n.backupMissingSong(
                      song.title,
                      shownArtist(song.artist, l10n.unknownArtist),
                    ),
                    minHeight: _missingSongRowHeight,
                  ),
              ],
            ),
            if (hasShowAll)
              ListMoreButton(
                icon: AppIcons.expandMore,
                label: l10n.backupMissingShowAll(missing.length),
                isInSheet: true,
                onPressed: () => setState(() => _isShowingAll = true),
              ),
          ],
        ],
      ),
    );
  }
}
