import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/oklch.dart';
import '../../core/widgets/whole_words.dart';
import 'memories_format.dart';
import 'memories_photos.dart';
import 'memories_view_model.dart';

/// `.mm-ago`: the song played most on this day a year ago, and the note written on it that day.
class YearAgoCard extends StatelessWidget {
  const YearAgoCard({super.key, required this.yearAgo});

  final YearAgo yearAgo;

  static const double _primaryShare = 0.14;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(AppSpacing.listSide, 0, AppSpacing.listSide, 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: mixOklch(colors.primary, colors.surfaceContainer, _primaryShare),
          borderRadius: BorderRadius.circular(AppRadii.large),
        ),
        child: Column(
          spacing: 12,
          children: [
            _TitleRow(day: yearAgo.day),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 14,
              children: [
                YearAgoPhoto(queue: yearAgo.queue),
                Expanded(child: _SongAndNote(yearAgo: yearAgo)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TitleRow extends StatelessWidget {
  const _TitleRow({required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Icon(AppIcons.history, size: 20, color: colors.primary),
        Expanded(
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Semantics(
                header: true,
                child: WholeWords(
                  child: Text(
                    AppLocalizations.of(context).memoriesYearAgo,
                    style: AppMemoriesText.yearAgoTitle.copyWith(color: colors.onSurface),
                  ),
                ),
              ),
              WholeWords(
                child: Text(
                  memoryFullDate(context, day),
                  style: AppMemoriesText.pageTime.copyWith(color: colors.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SongAndNote extends StatelessWidget {
  const _SongAndNote({required this.yearAgo});

  final YearAgo yearAgo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final note = yearAgo.note;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 3,
      children: [
        Text(
          yearAgo.song.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppMemoriesText.yearAgoSong.copyWith(color: colors.onSurface),
        ),
        WholeWords(
          child: Text(
            l10n.memoriesYearAgoPlays(yearAgo.song.playCount),
            style: AppMemoriesText.small.copyWith(color: colors.onSurfaceVariant),
          ),
        ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Icon(AppIcons.editNote, size: 17, color: colors.primary),
                Expanded(
                  child: Text(
                    l10n.memoriesNoteQuote(note.words),
                    style: AppMemoriesText.yearAgoNote.copyWith(color: colors.onSurface),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
