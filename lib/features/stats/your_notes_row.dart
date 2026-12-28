import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/pressable.dart';
import '../../data/providers.dart';
import '../../data/song_note_providers.dart';
import '../../shared/notes/note_date.dart';
import 'memories_photos.dart' show largeTextScale, textScaleOf;
import 'stats_cover.dart';
import 'stats_view_model.dart';

/// `.mm-nrow`: a note with its song. A tap plays the song, the pencil changes the note.
class YourNotesRow extends ConsumerWidget {
  const YourNotesRow({
    super.key,
    required this.written,
    required this.onPlay,
    required this.onChange,
  });

  final NoteOnSong written;
  final VoidCallback onPlay;
  final VoidCallback onChange;

  static const double _coverSize = 48;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final NoteOnSong(:note, :song) = written;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 4),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: l10n.yourNotesPlay(song.title, note.words),
              excludeSemantics: true,
              onTap: onPlay,
              child: Pressable(
                onTap: onPlay,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 12),
                  child: Row(
                    spacing: 14,
                    children: [
                      StatsCover(
                        song: StatsSong.of(song, playCount: 0),
                        size: _coverSize,
                        radius: AppRadii.smallCover,
                        artworkPx: StatsCover.smallArtworkPx,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 3,
                          children: [
                            Text(
                              l10n.songNoteQuoted(note.words),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppMemoriesText.notesRow.copyWith(color: colors.onSurface),
                            ),
                            Text(
                              l10n.memoriesNoteSong(
                                song.title,
                                noteDay(context, note.writtenAt, ref.watch(clockProvider)()),
                              ),
                              // One line would cut the date at large text.
                              maxLines: textScaleOf(context) >= largeTextScale ? 2 : 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppMemoriesText.notesRowSong.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: l10n.yourNotesChange(song.title),
            onPressed: onChange,
            icon: Icon(AppIcons.edit, color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
