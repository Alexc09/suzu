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
import '../../../core/widgets/pill_button.dart';
import '../../../data/backup/backup_document.dart';
import '../../../data/backup/backup_file_exception.dart';
import '../../../data/backup/backup_service.dart';
import 'backup_widgets.dart';
import 'backup_wording.dart';

/// The sheets of Restore from backup (design `openRestoreSheet`, `wrong`, `result`).

/// "Restore this backup?": what it holds, the warning, Cancel and Restore. Restore runs
/// [onRestore] with the button showing "Restoring…", then closes with its outcome (null when it
/// failed or the user cancelled).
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
  final Future<RestoreOutcome?> Function() onRestore;

  @override
  State<RestoreConfirmSheet> createState() => _RestoreConfirmSheetState();
}

class _RestoreConfirmSheetState extends State<RestoreConfirmSheet> {
  bool _isRestoring = false;

  Future<void> _restore() async {
    setState(() => _isRestoring = true);
    final outcome = await widget.onRestore();
    if (mounted) Navigator.of(context).pop(outcome);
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
    return BottomSheetFrame(
      title: l10n.backupRestoreConfirmTitle,
      subtitle: l10n.backupRestoreFileLine(
        backupWhen(context, widget.madeAt, widget.clock.now()),
        widget.fileName,
      ),
      footer: SheetActions(gap: AppSpacing.md, children: [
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
          ]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BackupContentsList(
            playlists:
                (document.playlists?.length ?? 0) + (document.smartPlaylists?.length ?? 0),
            favourites: document.favourites?.length ?? 0,
            ratings: document.ratings?.length ?? 0,
            tagFixes: document.tagFixCount,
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
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: l10n.backupRestoreWarningStrong,
                          style: const TextStyle(fontWeight: AppFontWeights.semiBoldPlus),
                        ),
                        TextSpan(text: ' ${l10n.backupRestoreWarningRest}'),
                      ],
                    ),
                    style: textStyle,
                  ),
                ),
              ],
            ),
          ),
        ],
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
      footer: SheetActions(gap: AppSpacing.md, children: [
            PillButton(
              label: l10n.backupChooseAnother,
              style: PillButtonStyle.tonal,
              onPressed: () => Navigator.of(context).pop(WrongFileAction.chooseAnother),
            ),
            PillButton(
              label: l10n.backupOk,
              onPressed: () => Navigator.of(context).pop(WrongFileAction.ok),
            ),
          ]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.md),
            child: Text(body, style: context.appText.note.copyWith(color: colors.onSurfaceVariant)),
          ),
          BackupCard(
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
        ],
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

  /// Songs shown before "Show all".
  static const int shownMissingSongs = 5;

  @override
  State<RestoreDoneSheet> createState() => _RestoreDoneSheetState();
}

class _RestoreDoneSheetState extends State<RestoreDoneSheet> {
  bool _isShowingAll = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final restored = widget.outcome.restored;
    final skips = widget.outcome.skips;
    final missing = skips.missingSongs;
    final shown = _isShowingAll
        ? missing
        : missing.take(RestoreDoneSheet.shownMissingSongs).toList();
    final muted = context.appText.note.copyWith(color: colors.onSurfaceVariant);
    return BottomSheetFrame(
      title: l10n.backupDoneTitle,
      subtitle: l10n.backupDoneFrom(
        backupWhen(context, widget.madeAt, widget.clock.now(), isInSentence: true),
        widget.fileName,
      ),
      footer: SheetActions(gap: AppSpacing.md, children: [
            PillButton(
              label: l10n.backupUndoRestore,
              icon: AppIcons.history,
              style: PillButtonStyle.tonal,
              onPressed: () => Navigator.of(context).pop(RestoreDoneAction.undo),
            ),
            PillButton(
              label: l10n.backupDone,
              onPressed: () => Navigator.of(context).pop(RestoreDoneAction.done),
            ),
          ]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BackupHeader(l10n.backupDoneWhatCameBack),
          BackupContentsList(
            playlists:
                (restored.playlists?.length ?? 0) + (restored.smartPlaylists?.length ?? 0),
            favourites: (restored.favourites?.length ?? 0) - skips.favourites,
            ratings: (restored.ratings?.length ?? 0) - skips.ratings,
            tagFixes: restored.tagFixCount - skips.tagFixes,
            hasSettings: restored.settings != null,
            isInSheet: true,
          ),
          BackupNote(l10n.backupDoneMusicNotTouched),
          if (missing.isNotEmpty) ...[
            BackupHeader(l10n.backupMissingHeader),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: Text(l10n.backupMissingSummary(missing.length), style: muted),
            ),
            BackupCountCard(
              isInSheet: true,
              rows: [
                for (final (label, count) in [
                  (l10n.backupMissingPlaylistSongs, skips.playlistSongs),
                  (l10n.backupHoldsFavourites, skips.favourites),
                  (l10n.backupHoldsRatings, skips.ratings),
                  (l10n.backupHoldsTagFixes, skips.tagFixes),
                  (l10n.backupMissingPlays, skips.plays),
                ])
                  if (count > 0)
                    BackupCountRow(icon: AppIcons.remove, label: label, value: '$count'),
              ],
            ),
            for (final song in shown)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.xs,
                ),
                child: Text(
                  l10n.backupMissingSong(song.title, shownArtist(song.artist, l10n.unknownArtist)),
                  style: muted,
                ),
              ),
            if (!_isShowingAll && missing.length > shown.length)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  child: TextButton(
                    onPressed: () => setState(() => _isShowingAll = true),
                    child: Text(l10n.backupMissingShowAll(missing.length)),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
