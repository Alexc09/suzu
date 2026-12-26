import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/artist_name.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/song_cover.dart';
import '../../core/widgets/whole_words.dart';
import '../../platform/artwork_cache.dart';
import 'home_state.dart';
import 'home_view_model.dart';

/// A horizontal strip of song items (spec §2 "Song strip item"): 196 wide, cover 44, title and a
/// second line. Short (20 songs at most), so it is built at once.
class HomeSongStrip extends StatelessWidget {
  const HomeSongStrip({super.key, required this.songs, required this.onPlay, this.secondLines});

  final List<HomeSong> songs;
  final void Function(int index) onPlay;

  /// Replaces the artist line per song (for example "23 plays").
  final List<String>? secondLines;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < songs.length; i++)
            Padding(
              padding: EdgeInsetsDirectional.only(end: i == songs.length - 1 ? 0 : AppSpacing.sm),
              child: _StripItem(
                song: songs[i],
                secondLine: secondLines?[i],
                onTap: () => onPlay(i),
              ),
            ),
        ],
      ),
    ),
  );
}

class _StripItem extends ConsumerWidget {
  const _StripItem({required this.song, required this.onTap, this.secondLine});

  final HomeSong song;
  final String? secondLine;
  final VoidCallback onTap;

  static const double _width = 196;
  static const double _minHeight = 60;

  /// `.sitem`: padding 8, 12 at the end.
  static const EdgeInsetsDirectional _padding = EdgeInsetsDirectional.fromSTEB(8, 8, 12, 8);

  /// `.sitem-t`: 13/17, weight 500.
  static const double _titleLineHeight = 17;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final artist = shownArtist(song.artist, l10n.unknownArtist);
    return SizedBox(
      width: _width,
      child: Material(
        color: colors.surfaceContainer,
        borderRadius: AppRadii.cardRadius,
        child: Pressable(
          onTap: onTap,
          borderRadius: AppRadii.cardRadius,
          isButton: true,
          semanticLabel: l10n.homePlaySong(song.title),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _minHeight),
            child: Padding(
              padding: _padding,
              child: Row(
                children: [
                  SongCover(
                    art: CoverArt(
                      seedKey: '${song.id}',
                      title: song.title,
                      artworkBytes: ref
                          .watch(
                            artworkProvider((
                              mediaStoreId: song.mediaStoreId,
                              sizePx: homeArtworkPx,
                            )),
                          )
                          .value,
                    ),
                    size: AppSizes.smallCover,
                    radius: AppRadii.smallCover,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // The card's name has the title already.
                        ExcludeSemantics(
                          child: Text(
                            song.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.appText.rowSubtitle.copyWith(
                              fontWeight: FontWeight.w500,
                              height: _titleLineHeight / context.appText.rowSubtitle.fontSize!,
                              color: colors.onSurface,
                            ),
                          ),
                        ),
                        WholeWords(
                          isOn: secondLine != null,
                          child: Text(
                            secondLine ?? artist,
                            // The app's own words ("1 play") wrap at large text; a name ends in "…".
                            maxLines: secondLine == null ? 1 : 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
