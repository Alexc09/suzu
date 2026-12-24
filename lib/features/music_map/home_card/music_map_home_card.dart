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

  /// With larger text the words go under the picture: beside it a long word would break.
  static const double _besidePictureMaxScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final line = hasAnalysedSongs ? l10n.homeMapLine : l10n.homeMapNotYetLine;
    const picture = ClipRRect(borderRadius: _pictureRadius, child: SmallTownPicture());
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
    final isBeside = MediaQuery.textScalerOf(context).scale(1) <= _besidePictureMaxScale;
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
                  child: isBeside
                      ? Row(
                          children: [
                            picture,
                            const SizedBox(width: _gap),
                            Expanded(child: words),
                            const SizedBox(width: _gap),
                            chevron,
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [picture, const Spacer(), chevron]),
                            const SizedBox(height: _gap),
                            words,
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
