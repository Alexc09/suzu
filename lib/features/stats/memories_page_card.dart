import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/whole_words.dart';
import '../../data/song_note_providers.dart';
import 'memories_format.dart';
import 'memories_note.dart';
import 'memories_photos.dart';
import 'memories_view_model.dart';

/// `.mm-page`: one month or week. The only place that reads a period, so only the pages that are
/// built are loaded.
///
/// The album measures its height before the layout: no `LayoutBuilder` may be in it.
class MemoryPageCard extends ConsumerWidget {
  const MemoryPageCard({
    super.key,
    required this.period,
    required this.overview,
    required this.width,
    required this.tiltDegrees,
    this.onNote,
  });

  final MemoryPeriod period;
  final MemoriesOverview overview;
  final double width;

  /// How far the photo is turned.
  final double tiltDegrees;

  /// A tap on a note. Null: the notes are only text.
  final ValueChanged<NoteOnSong>? onNote;

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(18, 18, 18, 20);
  static const double _gap = 14;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loading = ref.watch(memoryPageProvider(period));
    // Stays while a finished song loads the page again, so nothing blinks.
    final page = loading.value;
    final notes = ref.watch(memoryNotesProvider(period)).value ?? const <NoteOnSong>[];
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Container(
        width: width,
        padding: _padding,
        decoration: BoxDecoration(
          color: context.colors.surfaceContainer,
          borderRadius: BorderRadius.circular(AppRadii.large),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: _gap,
          children: [
            _TitleRow(
              heading: memoryPageHeading(
                context,
                period,
                today: overview.today,
                listeningMs: page?.listeningMs,
              ),
            ),
            if (page != null)
              ..._facts(context, page)
            else if (loading.hasError)
              _LoadError(onTryAgain: () => ref.invalidate(memoryPageProvider(period)))
            else
              const SizedBox(height: TopSongPhoto.usualHeight),
            for (final written in notes)
              MemoryNote(
                written: written,
                today: overview.today,
                onTap: switch (onNote) {
                  final onNote? => () => onNote(written),
                  null => null,
                },
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _facts(BuildContext context, MemoryPage page) {
    final l10n = AppLocalizations.of(context);
    final repeated = page.mostRepeated;
    final roomWidth = width - _padding.horizontal;
    final photoWidth = math.min(TopSongPhoto.widest, roomWidth);
    final besidePhoto = (roomWidth - photoWidth) / 2;
    return [
      if (page.mostPlayedSongs.isEmpty)
        Text(
          l10n.memoriesSongsGone,
          style: AppMemoriesText.sentence.copyWith(color: context.colors.onSurfaceVariant),
        )
      else
        Padding(
          // Not a Center: that would tell the album's height for the whole room, where the words
          // of the photo take fewer lines.
          padding: EdgeInsets.fromLTRB(besidePhoto, 4, besidePhoto, 2),
          child: TopSongPhoto(
            queue: page.mostPlayedSongs,
            tiltDegrees: tiltDegrees,
            width: photoWidth,
          ),
        ),
      if (repeated != null)
        _RepeatedLine(
          title: repeated.song.title,
          sentenceWith: (title) => l10n.memoriesPlayedOnDay(
            repeated.song.playCount,
            memoryWeekdayDate(context, repeated.day),
            title,
          ),
        ),
      if (page.firstHeardCount > 0)
        _FirstHeardRow(page: page, span: period.span, isFirstPage: overview.isFirst(period)),
    ];
  }
}

/// The title and the time beside it, or under it when large text leaves no room.
class _TitleRow extends StatelessWidget {
  const _TitleRow({required this.heading});

  final ({String title, String? time}) heading;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final time = heading.time;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 8,
      children: [
        Semantics(
          header: true,
          child: WholeWords(
            child: Text(
              heading.title,
              style: AppMemoriesText.pageTitle.copyWith(color: colors.onSurface),
            ),
          ),
        ),
        if (time != null)
          Padding(
            // The two texts stand on one line.
            padding: const EdgeInsets.only(bottom: 1),
            child: WholeWords(
              child: Text(
                time,
                style: AppMemoriesText.pageTime.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
          ),
      ],
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onTryAgain});

  final VoidCallback onTryAgain;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      spacing: AppSpacing.md,
      children: [
        Text(
          l10n.statsLoadError,
          textAlign: TextAlign.center,
          style: AppMemoriesText.sentence.copyWith(color: context.colors.onSurfaceVariant),
        ),
        PillButton(
          label: l10n.homeTryAgain,
          icon: AppIcons.refresh,
          style: PillButtonStyle.tonal,
          onPressed: onTryAgain,
        ),
      ],
    );
  }
}

/// "On Sat, Dec 5 you played Lily 6 times." The whole sentence comes from the translation, with the
/// title in bold. The title is put in after a stand-in is found, because its own words may also be
/// in the sentence ("On", "played").
class _RepeatedLine extends StatelessWidget {
  const _RepeatedLine({required this.title, required this.sentenceWith});

  final String title;
  final String Function(String title) sentenceWith;

  /// From Unicode's private part.
  static const String _placeOfTitle = '\uE000';

  @override
  Widget build(BuildContext context) {
    final around = sentenceWith(_placeOfTitle).split(_placeOfTitle);
    return Text.rich(
      TextSpan(
        children: [
          for (final (i, words) in around.indexed) ...[
            if (i > 0)
              TextSpan(
                text: title,
                style: const TextStyle(fontWeight: AppMemoriesText.titleInSentence),
              ),
            TextSpan(text: words),
          ],
        ],
      ),
      style: AppMemoriesText.sentence.copyWith(color: context.colors.onSurface),
    );
  }
}

/// Up to three small covers, "+5" for the rest, and how many songs were new.
class _FirstHeardRow extends StatelessWidget {
  const _FirstHeardRow({required this.page, required this.span, required this.isFirstPage});

  final MemoryPage page;
  final MemorySpan span;

  /// The user's first week or month with Suzu.
  final bool isFirstPage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final color = context.colors.onSurfaceVariant;
    final count = page.firstHeardCount;
    final moreCount = count - page.firstHeardCovers.length;
    final words = !isFirstPage
        ? l10n.memoriesFirstHeard(count)
        : switch (span) {
            MemorySpan.week => l10n.memoriesFirstWeek(count),
            MemorySpan.month => l10n.memoriesFirstMonth(count),
          };
    final covers = [
      FirstHeardSnaps(songs: page.firstHeardCovers),
      if (moreCount > 0) ...[
        const SizedBox(width: 6),
        ExcludeSemantics(
          child: Text(
            l10n.memoriesMoreCovers(moreCount),
            style: AppMemoriesText.moreCovers.copyWith(color: color),
          ),
        ),
      ],
    ];
    final sentence = WholeWords(
      child: Text(words, style: AppMemoriesText.small.copyWith(color: color)),
    );
    if (moreCount > 0 && textScaleOf(context) >= largeTextScale) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(children: covers),
          sentence,
        ],
      );
    }
    return Row(
      children: [
        ...covers,
        SizedBox(width: moreCount > 0 ? 14 : 4),
        Expanded(child: sentence),
      ],
    );
  }
}
