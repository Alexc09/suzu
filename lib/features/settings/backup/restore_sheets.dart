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
import '../../../core/widgets/action_rows.dart';
import '../../../core/widgets/option_rows.dart';
import '../../../core/widgets/own_route.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/sheet_lock.dart';
import '../../../core/widgets/whole_words.dart';
import '../../../data/backup/backup_document.dart';
import '../../../data/backup/backup_file_exception.dart';
import '../../../data/backup/backup_service.dart';
import 'backup_widgets.dart';
import 'backup_wording.dart';

/// Design `.im-missing .srow`.
const double _missingSongRowHeight = 56;

/// The sheets of Restore from backup (design `openRestoreSheet`, `wrong`, `result`).

/// "Restore this backup?": what it holds, the warning, Cancel and Restore. Restore runs
/// [onRestore] with the button showing "Restoring…", and can't be closed until that ends. The
/// caller keeps [onRestore]'s outcome.
class RestoreConfirmSheet extends StatefulWidget {
  const RestoreConfirmSheet({
    super.key,
    required this.document,
    required this.fileName,
    required this.madeAt,
    required this.clock,
    required this.onRestore,
  });

  final BackupDocument document;
  final String fileName;
  final DateTime madeAt;
  final Clock clock;
  final Future<void> Function() onRestore;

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
    final document = widget.document;
    final caution = AppColors.of(context);
    // Design `.stg-warn` (tonal-settings.css:54-57): 13/19, bold 650.
    final textStyle = context.appText.note.copyWith(
      color: caution.onCautionContainer,
      height: 19 / 13,
    );
    return SheetLock(
      isLocked: _isRestoring,
      child: BottomSheetFrame(
        title: l10n.backupRestoreConfirmTitle,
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
              label: _isRestoring ? l10n.backupRestoring : l10n.backupRestoreAction,
              icon: _isRestoring ? null : AppIcons.settingsBackupRestore,
              onPressed: _isRestoring ? null : _restore,
            ),
          ],
        ),
        child: Column(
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
            // The amber warning box (design `.stg-warn`): margin 12 16 0, padding 14 16, gap 12,
            // a 22 dp icon.
            Container(
              margin: const EdgeInsets.fromLTRB(
                AppSpacing.listSide,
                AppSpacing.md,
                AppSpacing.listSide,
                0,
              ),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 14),
              decoration: BoxDecoration(
                color: caution.cautionContainer,
                borderRadius: AppRadii.cardRadius,
              ),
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
                            TextSpan(text: ' ${l10n.backupRestoreWarningRest}'),
                          ],
                        ),
                        style: textStyle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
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
    final colors = context.colors;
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
      child: BackupCard(
        icon: AppIcons.checkCircle,
        title: l10n.backupNothingChangedTitle,
        body: l10n.backupNothingChangedBody,
        // The plain promise card on the page colour (design `stg-promise stg-nochange`).
        background: colors.surface,
        foreground: colors.onSurface,
        iconColor: colors.primary,
        bodyColor: colors.onSurfaceVariant,
        style: BackupCardStyle.inSheet,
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
  });

  final RestoreOutcome outcome;
  final String fileName;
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
    return BottomSheetFrame(
      title: l10n.backupDoneTitle,
      subtitle: l10n.backupDoneFrom(
        backupWhen(context, widget.madeAt, widget.clock.now(), isInSentence: true),
        widget.fileName,
      ),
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
          BackupNote(l10n.backupDoneMusicNotTouched),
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
