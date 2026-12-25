import 'package:flutter/material.dart';

import '../../../core/glass/glass.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/map_colors.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/whole_words.dart';
import '../../../data/music_map/map_kind.dart';
import '../map_kind_look.dart';
import '../map_kind_names.dart';

/// "208 of 631 songs are on the map so far. …", over the town while songs are missing on it.
class MapNote extends StatelessWidget {
  const MapNote({super.key, required this.onMap, required this.total, this.onTap});

  final int onMap;
  final int total;

  /// Shows the songs that are missing. Null: the note is only text.
  final VoidCallback? onTap;

  static const _padding = EdgeInsets.symmetric(horizontal: 12, vertical: 10);
  static const _iconSize = 20.0;
  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final color = context.appColors.onCautionContainer;
    final style = context.appText.mapNote.copyWith(color: color);
    Widget words(int onMap) => Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: l10n.mapSoFar(onMap, total),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          TextSpan(text: ' ${l10n.mapOthersJoin}'),
        ],
      ),
      style: style,
    );
    final note = Material(
      color: context.appColors.cautionContainer,
      borderRadius: AppRadii.cardRadius,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.cardRadius,
        child: Padding(
          padding: _padding,
          child: Row(
            children: [
              Icon(AppIcons.hourglassTop, size: _iconSize, color: color),
              const SizedBox(width: _gap),
              Expanded(
                // As high as the note can get: one more line would move the town while songs join.
                child: Stack(
                  alignment: AlignmentDirectional.centerStart,
                  children: [
                    Visibility(
                      visible: false,
                      maintainSize: true,
                      maintainAnimation: true,
                      maintainState: true,
                      child: words(total),
                    ),
                    words(onMap),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return onTap == null ? note : MergeSemantics(child: Semantics(button: true, child: note));
  }
}

const _barRadius = 20.0;
const _barMinHeight = 64.0;
const _barGap = 8.0;
const _barButtonGap = 10.0;
const _barButtonLines = 2;

/// The glass bar under the town: what a tap does, and the button for a walk.
class MapTownBar extends StatelessWidget {
  const MapTownBar({super.key, required this.onWalk});

  /// Null hides "Walk between neighbourhoods".
  final VoidCallback? onWalk;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return MapBarPane(
      children: [
        MapBarHint(icon: AppIcons.touchApp, text: l10n.mapTapHint),
        if (onWalk != null) ...[
          const SizedBox(height: _barButtonGap),
          PillButton(
            label: l10n.mapWalkButton,
            icon: AppIcons.directionsWalk,
            style: PillButtonStyle.tonal,
            maxLines: _barButtonLines,
            onPressed: onWalk,
          ),
        ],
      ],
    );
  }
}

/// The glass of a bar under the whole town, with its parts under each other.
class MapBarPane extends StatelessWidget {
  const MapBarPane({super.key, required this.children});

  final List<Widget> children;

  static const _padding = EdgeInsetsDirectional.fromSTEB(6, 10, 12, 12);

  @override
  Widget build(BuildContext context) => GlassPane(
    kind: GlassKind.undoCard,
    radius: _barRadius,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _barMinHeight),
      child: Padding(
        padding: _padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}

/// The first line of a [MapBarPane]: what the finger can do now.
class MapBarHint extends StatelessWidget {
  const MapBarHint({super.key, required this.icon, required this.text, this.isWarning = false});

  final IconData icon;
  final String text;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Icon(icon, color: isWarning ? colors.error : colors.primary),
        const SizedBox(width: _barGap),
        Expanded(
          child: Text(text, style: context.appText.mapHint.copyWith(color: colors.onSurface)),
        ),
      ],
    );
  }
}

/// The glass bar under an open neighbourhood: the way back, its name and its Play button.
class MapInsideBar extends StatelessWidget {
  const MapInsideBar({
    super.key,
    required this.kind,
    required this.shade,
    required this.songCount,
    required this.hasStylesApart,
    required this.onClose,
    required this.onPlay,
  });

  final MapKind kind;

  /// As in [mapKindShades].
  final int shade;
  final int songCount;

  /// See [mapKindLine].
  final bool hasStylesApart;
  final VoidCallback onClose;

  /// Null hides "Play J-pop".
  final VoidCallback? onPlay;

  static const _padding = EdgeInsetsDirectional.fromSTEB(8, 10, 12, 12);
  static const _nameGap = 2.0;
  static const _badgeSize = 40.0;
  static const _badgeIconSize = 22.0;
  static const _playHeight = 52.0;

  /// "Play" and a long name at large text.
  static const _playLines = 4;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final name = mapKindName(l10n, kind);
    return GlassPane(
      kind: GlassKind.undoCard,
      radius: _barRadius,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _barMinHeight),
        child: Padding(
          padding: _padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(AppIcons.arrowBack),
                    color: colors.onSurface,
                    tooltip: l10n.mapBackToTown,
                    onPressed: onClose,
                  ),
                  const SizedBox(width: _barGap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        WholeWords(
                          child: Text(
                            name,
                            style: context.appText.mapKindTitle.copyWith(color: colors.onSurface),
                          ),
                        ),
                        const SizedBox(height: _nameGap),
                        Text(
                          l10n.mapListKindMeta(
                            l10n.mapSongs(songCount),
                            mapKindLine(l10n, kind, hasStylesApart: hasStylesApart),
                          ),
                          style: context.appText.mapNote.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: _barGap),
                  SizedBox.square(
                    dimension: _badgeSize,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: MapColors.of(context).ofGenre(kind.genre, shade: shade).base,
                      ),
                      child: Icon(
                        mapKindIcon(kind),
                        size: _badgeIconSize,
                        color: colors.surface,
                        fill: 1,
                      ),
                    ),
                  ),
                ],
              ),
              if (onPlay != null) ...[
                const SizedBox(height: _barButtonGap),
                PillButton(
                  label: l10n.mapListPlayKind(name),
                  icon: AppIcons.playArrow,
                  isIconFilled: true,
                  height: _playHeight,
                  maxLines: _playLines,
                  onPressed: onPlay,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
