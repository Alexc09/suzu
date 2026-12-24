import 'package:flutter/material.dart';

import '../../../core/glass/glass.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/pill_button.dart';

/// "208 of 631 songs are on the map so far. …", over the town while songs are missing on it.
class MapNote extends StatelessWidget {
  const MapNote({super.key, required this.onMap, required this.total});

  final int onMap;
  final int total;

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
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.appColors.cautionContainer,
        borderRadius: AppRadii.cardRadius,
      ),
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
    );
  }
}

/// The glass bar under the town: what a tap does, and the button for a walk.
class MapTownBar extends StatelessWidget {
  const MapTownBar({super.key, required this.onWalk});

  /// Null hides "Walk between neighbourhoods".
  final VoidCallback? onWalk;

  static const _radius = 20.0;
  static const _padding = EdgeInsetsDirectional.fromSTEB(6, 10, 12, 12);
  static const _minHeight = 64.0;
  static const _iconGap = 8.0;
  static const _buttonGap = 10.0;
  static const _buttonLines = 2;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return GlassPane(
      kind: GlassKind.undoCard,
      radius: _radius,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _minHeight),
        child: Padding(
          padding: _padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(AppIcons.touchApp, color: colors.primary),
                  const SizedBox(width: _iconGap),
                  Expanded(
                    child: Text(
                      l10n.mapTapHint,
                      style: context.appText.mapHint.copyWith(color: colors.onSurface),
                    ),
                  ),
                ],
              ),
              if (onWalk != null) ...[
                const SizedBox(height: _buttonGap),
                PillButton(
                  label: l10n.mapWalkButton,
                  icon: AppIcons.directionsWalk,
                  style: PillButtonStyle.tonal,
                  maxLines: _buttonLines,
                  onPressed: onWalk,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
