import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/l10n/language_name.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/platform/artwork_cache.dart';

import 'choice_rows.dart';
import 'fix_similar_data.dart';
import 'tag_fix.dart';
import 'tag_fix_icons.dart';
import 'tag_fix_wording.dart';

/// "Fix similar songs too?" (spec §4.13, §6.9): the suggested songs, all
/// ticked. Closes with the ticked song ids for "Fix N songs", or null for
/// "Not now".
class FixSimilarSheet extends ConsumerStatefulWidget {
  const FixSimilarSheet({super.key, required this.request});

  final SimilarFixRequest request;

  @override
  ConsumerState<FixSimilarSheet> createState() => _FixSimilarSheetState();
}

class _FixSimilarSheetState extends ConsumerState<FixSimilarSheet> {
  late final Set<int> _ticked = {...widget.request.songIds};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final request = widget.request;
    final songs = ref.watch(similarSongsProvider(request)).value;
    final ticked = [
      for (final id in request.songIds)
        if (_ticked.contains(id)) id,
    ];
    return BottomSheetFrame(
      title: l10n.tagFixSimilarTitle,
      subtitle: _intro(l10n, request),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (songs == null)
            const ListSkeleton(rowCount: 3)
          else
            ChoiceGroup(
              children: [
                for (final song in songs)
                  _SimilarRow(
                    song: song,
                    choice: request.choice,
                    isTicked: _ticked.contains(song.id),
                    onToggle: () => setState(
                      () => _ticked.contains(song.id)
                          ? _ticked.remove(song.id)
                          : _ticked.add(song.id),
                    ),
                  ),
              ],
            ),
          SheetNote(icon: AppIcons.lightbulb, text: l10n.tagFixSimilarNote),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xl,
              0,
            ),
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                PillButton(
                  label: l10n.tagFixNotNow,
                  style: PillButtonStyle.outline,
                  onPressed: () => Navigator.of(context).pop(),
                ),
                PillButton(
                  label: l10n.tagFixFixSongs(ticked.length),
                  onPressed: () => Navigator.of(context).pop(ticked),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// "3 songs that sound like this are also tagged Khmer. …" (spec §4.13).
  String _intro(AppLocalizations l10n, SimilarFixRequest request) {
    final count = request.songIds.length;
    final language = request.aiLanguageCode == null
        ? ''
        : languageName(request.aiLanguageCode!, l10n);
    return switch (request.choice) {
      StyleChoice() => l10n.tagFixSimilarStyle(
        count,
        shortStyleName(request.aiTopStyle ?? ''),
      ),
      VoiceChoice() => l10n.tagFixSimilarVoice(count, language),
      _ => l10n.tagFixSimilarLanguage(count, language),
    };
  }
}

/// A suggested song: checkbox, cover, title and what the AI tagged it.
class _SimilarRow extends ConsumerWidget {
  const _SimilarRow({
    required this.song,
    required this.choice,
    required this.isTicked,
    required this.onToggle,
  });

  final SimilarSong song;
  final TagChoice choice;
  final bool isTicked;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final artwork = ref
        .watch(
          artworkProvider((
            mediaStoreId: song.mediaStoreId,
            sizePx: similarSongArtworkPx,
          )),
        )
        .value;
    final language = song.aiLanguageCode;
    final tagged = choice is StyleChoice
        ? l10n.tagFixTaggedStyle(shortStyleName(song.aiTopStyle ?? ''))
        : l10n.tagFixTaggedLanguage(
            language == null ? '' : languageName(language, l10n),
            percentOf(song.aiLanguageProbability ?? 0),
          );
    return Semantics(
      checked: isTicked,
      child: InkWell(
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Icon(
                isTicked ? AppIcons.checkBox : TagFixIcons.checkBoxOutlineBlank,
                fill: isTicked ? 1 : 0,
                color: isTicked ? colors.primary : colors.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.md),
              SongCover(
                art: CoverArt(
                  seedKey: '${song.id}',
                  title: song.title,
                  artworkBytes: artwork,
                ),
                size: AppSizes.smallCover,
                radius: AppRadii.smallCover,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                    Text(
                      tagged,
                      style: textTheme.bodySmall?.copyWith(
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
    );
  }
}
