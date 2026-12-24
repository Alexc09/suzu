import 'package:flutter/material.dart';

import '../../../core/glass/glass.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../data/music_map/map_walk.dart';
import '../../../shared/song_lists/playlist_length.dart';
import '../map_kind_names.dart';

/// Under the town: [bar], or in the same room [drawBar] while a walk is drawn or [card] while a walk
/// shows. Both bars always keep their room, so the town doesn't move when drawing begins. A card that
/// needs more room than the bars gets it.
class MapWalkFoot extends StatelessWidget {
  const MapWalkFoot({
    super.key,
    required this.card,
    required this.isSideways,
    required this.bar,
    this.drawBar,
    this.isDrawing = false,
  });

  /// Null while no walk shows. Hidden while [isDrawing].
  final MapWalkCard? card;

  /// The bar then hangs at the top of a column.
  final bool isSideways;
  final Widget bar;

  /// Null when no walk can be drawn.
  final Widget? drawBar;
  final bool isDrawing;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: isSideways ? Alignment.topCenter : Alignment.bottomCenter,
    children: [
      _keepingItsRoom(isVisible: card == null && !isDrawing, child: bar),
      if (drawBar case final drawBar?) _keepingItsRoom(isVisible: isDrawing, child: drawBar),
      if (!isDrawing) ?card,
    ],
  );

  /// Not visible, [child] can't be touched or read out.
  static Widget _keepingItsRoom({required bool isVisible, required Widget child}) => Visibility(
    visible: isVisible,
    maintainSize: true,
    maintainAnimation: true,
    maintainState: true,
    child: child,
  );
}

/// The walk on the map: how many songs and stops, how long, where it goes, Play, Save as playlist
/// and Clear (design tonal-map.css `.mp-pathcard`).
class MapWalkCard extends StatelessWidget {
  const MapWalkCard({
    super.key,
    required this.walk,
    required this.duration,
    required this.onPlay,
    required this.onSave,
    required this.onClear,
  });

  final MapWalk walk;

  /// Of all its songs together.
  final Duration duration;
  final VoidCallback onPlay;
  final VoidCallback onSave;
  final VoidCallback onClear;

  /// A longer walk shows its first and last stop only.
  static const _mostNamedStops = 4;
  static const _leftOut = '…';

  /// Songs of unknown length count nothing: a walk never takes "0 min".
  static const _shortest = Duration(minutes: 1);

  static const _radius = 20.0;
  static const _padding = EdgeInsetsDirectional.fromSTEB(14, 10, 6, 12);
  static const _lineGap = 2.0;
  static const _closeGap = 6.0;
  static const _buttonsGap = 8.0;
  static const _buttonsEnd = 8.0;
  static const _buttonHeight = 44.0;
  static const _buttonLines = 2;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final names = [for (final stop in walk.stops) mapKindName(l10n, stop.kind)];
    final title = l10n.mapWalkCardTitle(l10n.mapSongs(walk.songIds.length), names.length);
    final time = playlistLength(l10n, duration < _shortest ? _shortest : duration);
    final shownNames = names.length <= _mostNamedStops
        ? names
        : [names.first, _leftOut, names.last];
    return GlassPane(
      kind: GlassKind.undoCard,
      radius: _radius,
      child: Padding(
        padding: _padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  // A new walk is read out, with every stop.
                  child: Semantics(
                    container: true,
                    liveRegion: true,
                    label: '$title. ${l10n.mapWalkCardMeta(time, names.join(', '))}',
                    excludeSemantics: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: context.appText.mapHint.copyWith(color: colors.onSurface),
                        ),
                        const SizedBox(height: _lineGap),
                        Text(
                          l10n.mapWalkCardMeta(time, shownNames.reduce(l10n.mapWalkRoute)),
                          style: context.appText.mapNote.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: _closeGap),
                IconButton(
                  icon: const Icon(AppIcons.close),
                  color: colors.onSurfaceVariant,
                  tooltip: l10n.mapWalkClear,
                  onPressed: onClear,
                ),
              ],
            ),
            const SizedBox(height: _buttonsGap),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: _buttonsEnd),
              child: Wrap(
                spacing: AppSpacing.sm,
                children: [
                  PillButton(
                    label: l10n.play,
                    icon: AppIcons.playArrow,
                    isIconFilled: true,
                    isSmall: true,
                    height: _buttonHeight,
                    maxLines: _buttonLines,
                    onPressed: onPlay,
                  ),
                  PillButton(
                    label: l10n.mapWalkSave,
                    icon: AppIcons.playlistAdd,
                    style: PillButtonStyle.outline,
                    isSmall: true,
                    height: _buttonHeight,
                    maxLines: _buttonLines,
                    onPressed: onSave,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
