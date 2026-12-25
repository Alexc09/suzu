import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/pressable.dart';
import '../page/music_map_route.dart';
import 'small_town_picture.dart';

/// Home's card that opens the music map. It reads nothing of the library: Home opens with it at no
/// cost.
class MusicMapHomeCard extends StatelessWidget {
  const MusicMapHomeCard({super.key, required this.hasAnalysedSongs});

  final bool hasAnalysedSongs;

  // `.mp-entry` and `.mp-thumb`.
  static const double _minHeight = 88;
  static const double _gap = 14;
  static const double _textGap = 3;
  static const _pictureRadius = BorderRadius.all(Radius.circular(14));

  // With large text (tonal-map.css `.ch-big .mp-entry`).
  static const double _underPictureGap = 10;
  static const double _chevronGap = 8;

  /// From 130% text on the words stand under the picture: beside it a long word would break. A
  /// little less, because Android keeps 130% as 1.29999995.
  static const double _underPictureFromScale = 1.299;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final line = hasAnalysedSongs ? l10n.homeMapLine : l10n.homeMapNotYetLine;
    final chevron = Icon(AppIcons.chevronRight, color: colors.onSurfaceVariant);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.homeMapTitle,
          style: context.appText.mapKindTitle.copyWith(color: colors.onSurface),
        ),
        const SizedBox(height: _textGap),
        Text(line, style: context.appText.note.copyWith(color: colors.onSurfaceVariant)),
      ],
    );
    final isUnderPicture = MediaQuery.textScalerOf(context).scale(1) >= _underPictureFromScale;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.listSide),
      child: Material(
        color: colors.surfaceContainer,
        borderRadius: AppRadii.cardRadius,
        child: Semantics(
          container: true,
          button: true,
          label: '${l10n.homeMapTitle}, $line',
          child: Pressable(
            onTap: () => Navigator.of(context).push(musicMapRoute()),
            borderRadius: AppRadii.cardRadius,
            child: ExcludeSemantics(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _minHeight),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: isUnderPicture
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const ClipRRect(
                              borderRadius: _pictureRadius,
                              child: SmallTownPicture.wide(),
                            ),
                            const SizedBox(height: _underPictureGap),
                            Row(
                              children: [
                                Expanded(child: words),
                                const SizedBox(width: _chevronGap),
                                chevron,
                              ],
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            const ClipRRect(
                              borderRadius: _pictureRadius,
                              child: SmallTownPicture(),
                            ),
                            const SizedBox(width: _gap),
                            Expanded(child: words),
                            const SizedBox(width: _gap),
                            chevron,
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
