import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/word_in_sentence.dart';
import '../../core/settings/ai_enabled.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/page_bar.dart';
import '../../core/widgets/settings_group.dart';
import '../../core/widgets/whole_words.dart';
import '../../data/chords/known_progressions.dart';
import '../../data/chords/library_progressions.dart';
import '../../data/chords/library_progressions_repository.dart';
import '../../data/chords/own_progression.dart';
import '../../data/chords/own_progressions_repository.dart';
import '../../data/chords/progression_numbers.dart';
import '../../data/library_chords/library_chords_controller.dart';
import '../../data/providers.dart' show knownProgressionsProvider;
import '../song_lists/progression_words.dart' show progressionsWaitMessage;
import 'detected_progressions.dart';
import 'loop_numbers.dart';
import 'open_progressions.dart';
import 'progression_entry.dart';
import 'progression_facts.dart';

/// "Chord progressions" (prototype `tonal-progs-ui.js`, "Own page"): the user's own, then all that Suzu
/// knows, each with its numbers and how many of the user's songs have it.
class ChordProgressionsPage extends ConsumerWidget {
  const ChordProgressionsPage({super.key});

  static const double _topGap = AppSpacing.xs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final known = ref.watch(knownProgressionsProvider);
    final lists = progressionListsOf(known);
    final all = ref.watch(allProgressionsProvider);
    final own = ref.watch(ownProgressionsProvider).value ?? const <OwnProgression>[];
    final library = ref.watch(libraryProgressionsProvider).value;
    final songCounts = library?.songCountsByName ?? const <String, int>{};

    /// Null while a song still waits for its progressions: it may be the first one.
    int? songCountOf(String id) =>
        library != null && library.isCounted(id) ? songCounts[id] ?? 0 : null;

    final openSongs = ref.watch(openProgressionSongsProvider);
    VoidCallback? onTapOf(String id) =>
        openSongs != null && (songCountOf(id) ?? 0) > 0 ? () => openSongs(context, id) : null;

    ProgressionEntry entryOf(KnownProgression progression) {
      final forms = progressionFormsOf(progression.name, all);
      return ProgressionEntry(
        name: progression.hasUsualName ? l10n.chordProgressionName(progression.name) : null,
        numbers: forms.major.first,
        otherNumbers: forms.major.skip(1).toList(),
        songCount: songCountOf(progression.name),
        difference: progressionDifference(l10n, progression),
        minorNumbers: forms.minor,
        onTap: onTapOf(progression.name),
      );
    }

    return PageScaffold(
      title: l10n.progressionsPageTitle,
      body: PageListView(
        topGap: _topGap,
        children: [
          _IntroCard(
            library: library,
            // From the same read as the list below, so the two always agree.
            detectedCount: library == null
                ? null
                : detectedProgressionCountOf(
                    known,
                    songCounts.keys.toSet(),
                    hasWaitingSongs: library.waitingSongIds.isNotEmpty,
                  ),
            hasFailed: ref.watch(hasProgressionsFailedProvider),
          ),
          if (library?.songsWithChordsCount == 0) const _AnalyseChordsRow(),
          GroupLabel(l10n.progressionsPageYours),
          if (own.isNotEmpty)
            _EntryCard(
              bottom: ActionRows.gapToCard,
              children: [
                for (final progression in own)
                  ProgressionEntry(
                    key: ValueKey(progression.id),
                    name: progression.name,
                    numbers: [for (final step in progression.steps) step.text],
                    songCount: songCountOf(progression.id),
                    minorNumbers: progressionFormsOf(progression.id, all).minor,
                    onTap: onTapOf(progression.id),
                    onEdit: () => openOwnProgressionEditor(context, edited: progression),
                  ),
              ],
            ),
          ActionRows(
            children: [
              ActionRowButton(
                icon: AppIcons.add,
                title: l10n.progressionsPageAdd,
                onTap: () => openOwnProgressionEditor(context),
              ),
            ],
          ),
          for (final group in ProgressionGroup.values) ...[
            if (lists.named[group] case final named?) ...[
              GroupLabel(l10n.progressionsPageGroup(group.name)),
              _EntryCard(children: [for (final progression in named) entryOf(progression)]),
            ],
            if (group == ProgressionGroup.pop && lists.loops.isNotEmpty) ...[
              GroupLabel(l10n.progressionsPageLoops),
              const _LoopsNote(),
              _EntryCard(children: [for (final loop in lists.loops) entryOf(loop)]),
            ],
          ],
        ],
      ),
    );
  }
}

/// `.pi-intro-card`: how many songs can match, what the numbers mean, how many are detected, and why a
/// count may still grow.
class _IntroCard extends StatelessWidget {
  const _IntroCard({required this.library, required this.detectedCount, required this.hasFailed});

  /// Null while it loads.
  final LibraryProgressions? library;

  /// As [detectedProgressionCountOf].
  final int? detectedCount;
  final bool hasFailed;

  static const EdgeInsets _margin = EdgeInsets.fromLTRB(16, 8, 16, 8);
  static const EdgeInsets _padding = EdgeInsets.symmetric(horizontal: 16, vertical: 14);
  static const double _iconSize = 20;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final library = this.library;
    final songCount = library?.songsWithChordsCount;
    final waitingCount = library?.waitingSongIds.length ?? 0;
    return Container(
      margin: _margin,
      padding: _padding,
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: AppRadii.cardRadius,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.md,
        children: [
          Icon(AppIcons.info, size: _iconSize, color: colors.onSecondaryContainer),
          Expanded(
            child: WholeWords(
              child: Text(
                joinSentences(l10n, [
                  if (songCount == 0)
                    l10n.progressionsPageNoChords
                  else if (songCount != null)
                    l10n.progressionSongsWithChords(songCount),
                  l10n.progressionsPageStep,
                  if (detectedCount case final detected? when (songCount ?? 0) > 0)
                    l10n.progressionsPageDetected(detected),
                  ?progressionsWaitMessage(l10n, waitingCount, hasFailed: hasFailed),
                ]),
                style: AppChordsText.progressionChords.copyWith(color: colors.onSecondaryContainer),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// While no song has chords: the way to get them for all songs, then how far that is. Without AI
/// features nothing is analysed, so there is no row.
class _AnalyseChordsRow extends ConsumerWidget {
  const _AnalyseChordsRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final openSheet = ref.watch(openAllChordsSheetProvider);
    if (openSheet == null || !ref.watch(aiEnabledProvider)) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final run = ref.watch(libraryChordsProvider);
    final isRunning = run.hasSongsLeft;
    return ActionRows(
      top: AppSpacing.sm,
      bottom: AppSpacing.sm,
      children: [
        ActionRowButton(
          icon: AppIcons.musicNote,
          title: isRunning ? l10n.allChordsRunning : l10n.allChordsTitle,
          subtitle: isRunning ? l10n.allChordsProgress(run.doneCount, run.totalCount) : null,
          onTap: isRunning ? null : () => openSheet(context, ref),
        ),
      ],
    );
  }
}

/// `.pi-sub`.
class _LoopsNote extends StatelessWidget {
  const _LoopsNote();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.textSide, 0, AppSpacing.textSide, AppSpacing.sm),
    child: Text(
      AppLocalizations.of(context).progressionsPageLoopsNote,
      style: ProgressionText.small.copyWith(color: context.colors.onSurfaceVariant),
    ),
  );
}

/// `.sgroup.pi-group`: a card with a line between two progressions.
class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.children, this.bottom = AppSpacing.sm});

  final List<Widget> children;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.listSide, 0, AppSpacing.listSide, bottom),
      child: Material(
        color: colors.surfaceContainer,
        borderRadius: AppRadii.cardRadius,
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, child) in children.indexed) ...[
              if (index > 0) const Divider(height: 1, thickness: 1),
              child,
            ],
          ],
        ),
      ),
    );
  }
}
