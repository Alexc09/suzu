import 'package:flutter/material.dart';

import '../../../core/format/artist_name.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/action_rows.dart';
import '../../../core/widgets/option_rows.dart';
import '../../../data/backup/placed_songs.dart';
import '../../../data/backup/song_restore_result.dart';
import 'backup_widgets.dart';
import 'backup_wording.dart';

/// In "Restore this backup?": how many songs the backup has, and what happens to them. Yellow where
/// Android lets no app add songs.
class RestoreSongsCard extends StatelessWidget {
  const RestoreSongsCard(this.picked, {super.key});

  final PickedRestoreWithSongs picked;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final caution = AppColors.of(context);
    final content = picked.content;
    final counts = content.counts;
    final canRestore = picked.canRestoreSongs;
    final songs = counts.toAdd + counts.hereAlready + counts.inTheWay + counts.notRestorable;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: BackupCard(
        icon: AppIcons.libraryMusic,
        title: l10n.songRestoreConfirmSongs(songs),
        body: canRestore
            ? [
                [
                  l10n.songRestoreConfirmAdded(counts.toAdd, backupSize(l10n, counts.songBytes)),
                  if (counts.hereAlready > 0) l10n.songRestoreConfirmHere(counts.hereAlready),
                ].join(' '),
                if (counts.inTheWay > 0) l10n.songRestoreConfirmInTheWay(counts.inTheWay),
                if (counts.toOtherFolder > 0) l10n.songRestoreConfirmToMusic(counts.toOtherFolder),
                if (counts.notRestorable > 0)
                  l10n.songRestoreConfirmNotRestorable(counts.notRestorable),
                if (content.neverInBackup > 0)
                  l10n.songRestoreConfirmNeverInBackup(content.neverInBackup),
                if (content.damagedFiles.isNotEmpty) l10n.songRestoreConfirmDamagedParts,
              ].join('\n\n')
            : l10n.songRestoreOldAndroidBody,
        background: canRestore ? colors.surface : caution.cautionContainer,
        foreground: canRestore ? colors.onSurface : caution.onCautionContainer,
        iconColor: canRestore ? colors.onSurfaceVariant : null,
        bodyColor: canRestore ? colors.onSurfaceVariant : null,
        style: BackupCardStyle.inSheet,
      ),
    );
  }
}

/// A row of a [ShortList].
typedef ShortListRow = ({IconData icon, String title, String? subtitle});

/// Up to 5 rows all show. A longer list starts with 3 and has "Show all {count}", as the lists of songs
/// that a backup left out.
class ShortList extends StatefulWidget {
  const ShortList({super.key, required this.rows});

  final List<ShortListRow> rows;

  static const int _mostRowsShown = 5;
  static const int _firstRows = 3;

  @override
  State<ShortList> createState() => _ShortListState();
}

class _ShortListState extends State<ShortList> {
  static const double _rowHeight = 56;

  bool _isShowingAll = false;

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    final hasShowAll = rows.length > ShortList._mostRowsShown && !_isShowingAll;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OptionList(
          bottom: hasShowAll ? ActionRows.gapToCard : AppSpacing.lg,
          children: [
            for (final row in hasShowAll ? rows.take(ShortList._firstRows) : rows)
              OptionRow(
                icon: row.icon,
                title: row.title,
                subtitle: row.subtitle,
                minHeight: _rowHeight,
              ),
          ],
        ),
        if (hasShowAll)
          ListMoreButton(
            icon: AppIcons.expandMore,
            label: AppLocalizations.of(context).backupMissingShowAll(rows.length),
            isInSheet: true,
            onPressed: () => setState(() => _isShowingAll = true),
          ),
      ],
    );
  }
}

ShortListRow songRow(
  AppLocalizations l10n,
  RestoreSongName song, {
  IconData icon = AppIcons.musicOff,
  String? subtitle,
}) => (
  icon: icon,
  title: l10n.backupMissingSong(song.title, shownArtist(song.artist, l10n.unknownArtist)),
  subtitle: subtitle,
);

/// The row "Songs" of "Backup restored".
class RestoredSongsRow extends StatelessWidget {
  const RestoredSongsRow(this.result, {super.key});

  final SongRestoreResult result;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BackupCountCard(
      isInSheet: true,
      rows: [
        BackupCountRow(
          icon: AppIcons.libraryMusic,
          label: l10n.songRestoreSongsRow,
          value: l10n.songRestoreSongsAdded(result.added, result.hereAlready),
        ),
      ],
    );
  }
}

/// In "Backup restored", below its notes: the songs left out, the folders that were switched on, and
/// the songs in another folder than before.
class RestoredSongsDetails extends StatelessWidget {
  const RestoredSongsDetails(this.result, {super.key});

  final SongRestoreResult result;

  static String _reason(AppLocalizations l10n, LeftOutReason reason) => switch (reason) {
    LeftOutReason.neverInBackup => l10n.songRestoreReasonNeverInBackup,
    LeftOutReason.damaged => l10n.songRestoreReasonDamaged,
    LeftOutReason.noSong => l10n.songRestoreReasonNoSong,
    LeftOutReason.notSupported => l10n.songRestoreReasonNotSupported,
    LeftOutReason.inTheWay => l10n.songRestoreReasonInTheWay,
    LeftOutReason.writeFailed => l10n.songRestoreReasonWriteFailed,
    LeftOutReason.notFound => l10n.songRestoreReasonNotFound,
  };

  static String _folderLabel(String path) {
    final relative = songPlaceOf('$path/')?.relativePath ?? path;
    return relative.endsWith('/') ? relative.substring(0, relative.length - 1) : relative;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final folders = [
      // What the user had chosen differently comes first.
      ...result.switchedOnFolders.where((folder) => folder.wasOffByUser),
      ...result.switchedOnFolders.where((folder) => !folder.wasOffByUser),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (result.notShownAsMusic.isNotEmpty)
          BackupNote(l10n.songRestoreHiddenNote(result.notShownAsMusic.length)),
        if (result.inFoldersOff.isNotEmpty)
          BackupNote(l10n.songRestoreFolderOffNote(result.inFoldersOff.length)),
        if (result.leftOut.isNotEmpty)
          _Section(
            header: l10n.songRestoreLeftOutHeader,
            rows: [
              for (final song in result.leftOut)
                songRow(l10n, song.name, subtitle: _reason(l10n, song.reason)),
            ],
          ),
        if (folders.isNotEmpty)
          _Section(
            header: l10n.songRestoreFoldersHeader,
            body: l10n.songRestoreFoldersBody(folders.length),
            rows: [
              for (final folder in folders)
                (
                  icon: AppIcons.folder,
                  title: _folderLabel(folder.path),
                  subtitle: folder.wasOffByUser ? l10n.songRestoreFolderWasOff : null,
                ),
            ],
          ),
        if (result.movedToMusic.isNotEmpty)
          _Section(
            header: l10n.songRestoreMovedHeader,
            body: l10n.songRestoreMovedBody(result.movedToMusic.length),
            rows: [
              for (final song in result.movedToMusic)
                songRow(l10n, song, icon: AppIcons.libraryMusic),
            ],
          ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.header, this.body, required this.rows});

  final String header;
  final String? body;
  final List<ShortListRow> rows;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: AppSpacing.sm),
      BackupHeader(header),
      if (body case final body?)
        // As under "Not on this phone" (design `.stg-gone-p`).
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, 10),
          child: Text(
            body,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: context.colors.onSurface),
          ),
        ),
      ShortList(rows: rows),
    ],
  );
}
