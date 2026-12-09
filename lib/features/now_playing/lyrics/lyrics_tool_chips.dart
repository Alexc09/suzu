import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/chords/chords_settings.dart';
import '../../../data/lyrics/lyrics_models.dart';
import '../../../data/lyrics/lyrics_settings.dart';
import '../chords/chords_view_model.dart';
import 'lyrics_view_model.dart';

/// The Karaoke, Translation and With chords chips above the lyrics (design `.np-ltools`). They switch the
/// same settings as Settings › Lyrics. Karaoke shows only for lyrics with word timing,
/// Translation only for lyrics with a translation, With chords only for lyrics with times once the
/// song is analysed; no chips without lyrics.
class LyricsToolChips extends ConsumerWidget {
  const LyricsToolChips({super.key, required this.songId});

  final int songId;

  /// `.np-ltools { padding-top: 10px }`.
  static const double _topGap = 10;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final view = ref.watch(lyricsViewProvider(songId)).value;
    if (view is! LyricsShown) return const SizedBox.shrink();
    final settings = ref.watch(lyricsSettingsProvider);
    final controller = ref.read(lyricsSettingsProvider.notifier);
    final hasKaraoke = view.lyrics.hasWordTiming;
    final hasTranslation = view.lyrics.hasTranslation;
    final hasChords =
        view.lyrics is SyncedLyrics && ref.watch(lyricsChordsProvider(songId)) != null;
    if (!hasKaraoke && !hasTranslation && !hasChords) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xs, _topGap, AppSpacing.xs, 2),
      child: Wrap(
        spacing: AppSpacing.sm,
        children: [
          if (hasKaraoke)
            FilterChip(
              label: Text(l10n.lyricsKaraoke),
              labelStyle: NowPlayingText.chipLabel,
              selected: settings.isKaraokeWordByWord,
              onSelected: controller.setKaraokeWordByWord,
            ),
          if (hasTranslation)
            FilterChip(
              label: Text(l10n.lyricsTranslation),
              labelStyle: NowPlayingText.chipLabel,
              selected: settings.showsTranslation,
              onSelected: controller.setShowTranslation,
            ),
          if (hasChords)
            FilterChip(
              label: Text(l10n.lyricsWithChords),
              labelStyle: NowPlayingText.chipLabel,
              selected: ref.watch(chordsSettingsProvider.select((s) => s.isWithLyrics)),
              onSelected: (isOn) => ref
                  .read(chordsSettingsProvider.notifier)
                  .change((settings) => settings.copyWith(isWithLyrics: isOn)),
            ),
        ],
      ),
    );
  }
}
