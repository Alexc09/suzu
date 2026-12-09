import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/lyrics/lyrics_settings.dart';
import 'lyrics_view_model.dart';

/// The Karaoke and Translation chips above the lyrics (design `.np-ltools`). They switch the
/// same settings as Settings › Lyrics. Karaoke shows only for lyrics with word timing,
/// Translation only for lyrics with a translation; no chips without lyrics.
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
    if (!hasKaraoke && !hasTranslation) return const SizedBox.shrink();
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
        ],
      ),
    );
  }
}
