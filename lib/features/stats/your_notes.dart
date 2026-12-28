import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/action_rows.dart';
import '../../core/widgets/whole_words.dart';
import '../../data/song_note_providers.dart';
import '../../shared/notes/song_note_flow.dart';
import 'memories_view_model.dart';
import 'stats_card.dart';
import 'stats_seams.dart';
import 'your_notes_row.dart';
import 'your_notes_view_model.dart';

/// Your stats › Memories › Your notes: every note on a song, the last written first. A sliver, as
/// there can be any number of notes: only the rows near the screen are built.
class YourNotesSliver extends ConsumerWidget {
  const YourNotesSliver({super.key});

  static const double _gapBelow = 8;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loading = ref.watch(songNotesProvider);
    final notes = loading.value;
    // Not before the album above it, which would push it down.
    if (!ref.watch(memoriesReadyProvider) || (notes == null && !loading.hasError)) {
      return const SliverToBoxAdapter();
    }
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: _Heading(count: notes?.length ?? 0)),
        if (notes == null)
          SliverToBoxAdapter(
            child: StatsLoadError(onTryAgain: () => ref.invalidate(songNotesProvider)),
          )
        else if (notes.isEmpty)
          const SliverToBoxAdapter(child: _NoNotes())
        else
          _NotesCard(notes: notes),
        const SliverToBoxAdapter(child: SizedBox(height: _gapBelow)),
      ],
    );
  }
}

/// `.mm-h3`: the name, and how many notes there are.
class _Heading extends StatelessWidget {
  const _Heading({required this.count});

  final int count;

  static const double _countSize = 22;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.textSide, 20, AppSpacing.textSide, 10),
      child: MergeSemantics(
        child: Semantics(
          header: true,
          child: Row(
            spacing: 8,
            children: [
              Flexible(
                child: Text(
                  l10n.yourNotesTitle,
                  style: AppMemoriesText.notesHeading.copyWith(color: colors.onSurface),
                ),
              ),
              if (count > 0)
                Container(
                  constraints: const BoxConstraints(minWidth: _countSize, minHeight: _countSize),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: ShapeDecoration(
                    shape: const StadiumBorder(),
                    color: colors.surfaceContainerHigh,
                  ),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: Text(
                      NumberFormat.decimalPattern(l10n.localeName).format(count),
                      style: AppMemoriesText.notesCount.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// `.mm-notes`
class _NotesCard extends ConsumerWidget {
  const _NotesCard({required this.notes});

  final List<NoteOnSong> notes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    void playFrom(int index) => ref.read(statsPlaySongsProvider)(
      [for (final written in notes) written.song.id],
      listName: AppLocalizations.of(context).yourNotesTitle,
      startIndex: index,
    );
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
      sliver: DecoratedSliver(
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: BorderRadius.circular(AppRadii.large),
        ),
        sliver: SliverList.separated(
          itemCount: notes.length,
          separatorBuilder: (_, _) => Divider(height: 1, thickness: 1, color: colors.outline),
          itemBuilder: (context, index) => YourNotesRow(
            written: notes[index],
            onPlay: () => playFrom(index),
            onChange: () => openSongNote(context, song: notes[index].song, note: notes[index].note),
          ),
        ),
      ),
    );
  }
}

/// Before the first note: a note for the song that plays. Faded while none of the library plays.
class _NoNotes extends ConsumerWidget {
  const _NoNotes();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final song = ref.watch(playingLibrarySongProvider).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ActionRows(
          bottom: 0,
          children: [
            ActionRowButton(
              icon: AppIcons.editNote,
              title: l10n.yourNotesAdd,
              subtitle: song?.title,
              onTap: song == null ? null : () => openSongNote(context, song: song),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 2, 24, 8),
          child: WholeWords(
            child: Text(
              l10n.yourNotesHint,
              style: AppMemoriesText.small.copyWith(color: context.colors.onSurfaceVariant),
            ),
          ),
        ),
      ],
    );
  }
}
