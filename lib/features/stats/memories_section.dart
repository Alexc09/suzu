import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/whole_words.dart';
import '../../data/song_note_providers.dart';
import 'memories_album.dart';
import 'memories_view_model.dart';
import 'memories_year_ago.dart';
import 'stats_card.dart';

/// Your stats › Memories: an album with a page for each month (weeks in the first month), and a
/// year ago today above it.
class MemoriesSection extends ConsumerStatefulWidget {
  const MemoriesSection({super.key, this.onNote, this.notes});

  /// A tap on a note of a page. Null: notes are only text.
  final ValueChanged<NoteOnSong>? onNote;

  /// Shown below the album, and below the card that is there before the first play.
  final Widget? notes;

  @override
  ConsumerState<MemoriesSection> createState() => _MemoriesSectionState();
}

class _MemoriesSectionState extends ConsumerState<MemoriesSection> {
  /// Midnight may have passed while the app was away; no timer waits for it.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => ref.invalidate(memoriesOverviewProvider));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(memoriesOverviewProvider);
    final overview = loading.value;
    final yearAgo = ref.watch(yearAgoProvider);
    if (overview == null && !loading.hasError) return const SizedBox.shrink();
    // It lies above the album: shown later, it would push the album down.
    if (overview != null && !yearAgo.hasValue && !yearAgo.hasError) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StatsSectionHeading(AppLocalizations.of(context).memoriesTitle),
          if (overview == null)
            _LoadError(onTryAgain: () => ref.invalidate(memoriesOverviewProvider))
          else if (overview.periods.isEmpty)
            const _EmptyCard()
          else ...[
            if (yearAgo.value case final yearAgo?) YearAgoCard(yearAgo: yearAgo),
            MemoriesAlbum(overview: overview, onNote: widget.onNote),
            if (overview.age == MemoryAge.underAMonth) const _WeeksNote(),
          ],
          ?widget.notes,
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onTryAgain});

  final VoidCallback onTryAgain;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return EmptyState(
      icon: AppIcons.errorIcon,
      title: l10n.statsLoadError,
      actions: [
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

/// `.mm-empty`: before the first play.
class _EmptyCard extends StatelessWidget {
  const _EmptyCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return StatsCard(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
      child: Column(
        spacing: 6,
        children: [
          Icon(AppIcons.photoAlbum, size: 36, color: colors.primary),
          Semantics(
            header: true,
            child: WholeWords(
              child: Text(
                l10n.memoriesEmptyTitle,
                textAlign: TextAlign.center,
                style: AppMemoriesText.emptyTitle.copyWith(color: colors.onSurface),
              ),
            ),
          ),
          WholeWords(
            child: Text(
              l10n.memoriesEmptyText,
              textAlign: TextAlign.center,
              style: AppMemoriesText.emptyText.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

/// `.mm-weeks`: only while the pages are weeks.
class _WeeksNote extends StatelessWidget {
  const _WeeksNote();

  @override
  Widget build(BuildContext context) {
    final color = context.colors.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.textSide, 4, AppSpacing.textSide, 0),
      child: Row(
        spacing: 8,
        children: [
          Icon(AppIcons.eventUpcoming, size: 18, color: color),
          Expanded(
            child: WholeWords(
              child: Text(
                AppLocalizations.of(context).memoriesWeeksNote,
                style: AppMemoriesText.small.copyWith(color: color),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
