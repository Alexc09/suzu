import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/oklch.dart';
import '../../core/widgets/pressable.dart';
import '../../data/song_note_providers.dart';
import 'memories_format.dart';
import 'memories_photos.dart' show largeTextScale, textScaleOf;

/// `.mm-quote`: a note of the user on its page, with the song and the date it was written.
class MemoryNote extends StatelessWidget {
  const MemoryNote({super.key, required this.written, required this.today, this.onTap});

  final NoteOnSong written;
  final DateTime today;

  /// Null: it is only text.
  final VoidCallback? onTap;

  static const BorderRadius _corners = BorderRadius.horizontal(
    left: Radius.circular(4),
    right: Radius.circular(14),
  );
  static const double _tiltDegrees = -0.6;
  static const double _primaryShare = 0.09;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final paper = ClipRRect(
      borderRadius: _corners,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
        decoration: BoxDecoration(
          color: mixOklch(colors.primary, colors.surfaceContainer, _primaryShare),
          border: Border(left: BorderSide(color: colors.primary, width: 3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            Text(
              l10n.songNoteQuoted(written.note.words),
              style: AppMemoriesText.quote.copyWith(color: colors.onSurface),
            ),
            Text(
              l10n.memoriesNoteSong(
                written.song.title,
                memoryShortDate(context, written.note.writtenAt, today: today),
              ),
              // One line would cut the date at large text.
              maxLines: textScaleOf(context) >= largeTextScale ? 2 : 1,
              overflow: TextOverflow.ellipsis,
              style: AppMemoriesText.quoteSong.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
    return MergeSemantics(
      child: RotationTransition(
        turns: const AlwaysStoppedAnimation(_tiltDegrees / 360),
        child: onTap == null
            ? paper
            : Pressable(isButton: true, onTap: onTap, borderRadius: _corners, child: paper),
      ),
    );
  }
}
