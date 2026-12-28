import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/action_rows.dart';
import '../../core/widgets/double_tap_guard.dart';
import '../../core/widgets/min_touch_target.dart';
import '../../data/database/app_database.dart' show Song, SongNote;
import '../../data/providers.dart' show clockProvider;
import '../../shared/notes/note_date.dart';
import '../../shared/notes/song_note_flow.dart';
import 'song_info_card.dart';
import 'song_info_parts.dart';

/// Under the rating: "Add a note", or the note with Change and Delete (design tonal-memories.js
/// `noteInfoHTML`).
class SongInfoNote extends ConsumerWidget {
  const SongInfoNote({super.key, required this.song, required this.note});

  final Song song;
  final SongNote? note;

  static const double _linksGap = 18;
  static const double _linksTop = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final note = this.note;
    if (note == null) {
      return ActionRowButton(
        icon: AppIcons.editNote,
        title: l10n.songNoteAdd,
        subtitle: l10n.songNoteAddHint,
        onTap: () => openSongNote(context, song: song),
      );
    }
    final colors = context.colors;
    final day = noteDay(context, note.writtenAt, ref.watch(clockProvider)());
    return SongInfoCard(
      child: MinTouchTargetArea(
        child: Padding(
          padding: songInfoRowPadding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(AppIcons.editNote, size: songInfoRowIconSize, color: colors.onSurfaceVariant),
              const SizedBox(width: songInfoRowIconGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.songNoteWithDate(day), style: songInfoLabelStyle(context)),
                    Text(
                      l10n.songNoteQuoted(note.words),
                      style: AppNoteText.card.copyWith(color: colors.onSurface),
                    ),
                    const SizedBox(height: _linksTop),
                    Wrap(
                      spacing: _linksGap,
                      children: [
                        _Link(
                          label: l10n.songNoteCardChange,
                          semanticsLabel: l10n.songNoteChange,
                          onPressed: () => openSongNote(context, song: song, note: note),
                        ),
                        _Link(
                          label: l10n.songNoteDelete,
                          semanticsLabel: l10n.songNoteDeleteLabel,
                          onPressed: () {
                            // "Add a note" comes to the same place.
                            DoubleTapGuard.ignoreSecondTap(context);
                            deleteSongNote(context, song.id);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// `.link-btn`: 40 high, with a touch area of 48.
class _Link extends StatelessWidget {
  const _Link({required this.label, required this.semanticsLabel, required this.onPressed});

  final String label;
  final String semanticsLabel;
  final VoidCallback onPressed;

  static const double _height = 40;

  @override
  Widget build(BuildContext context) => MinTouchTarget(
    child: TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(0, _height),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: context.appText.note.copyWith(fontWeight: FontWeight.w600),
      ),
      child: Text(label, semanticsLabel: semanticsLabel),
    ),
  );
}
