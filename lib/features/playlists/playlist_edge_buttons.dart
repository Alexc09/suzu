import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/soft_buttons.dart';

/// Shuffle and Play on the lower edge of a playlist's covers. They stay, switched off, when the
/// filter leaves no songs.
class PlaylistEdgeButtons extends StatelessWidget {
  const PlaylistEdgeButtons({
    super.key,
    required this.hasShuffle,
    required this.onPlay,
    required this.onShuffle,
    required this.onShuffleOptions,
  });

  static const double playSize = 64;
  static const double _playRadius = 22;
  static const double _playIcon = 34;
  static const double _shuffleSize = 48;
  static const double _gap = 12;

  /// As Library's Shuffle.
  static const double _offOpacity = 0.38;

  final bool hasShuffle;
  final VoidCallback? onPlay;
  final VoidCallback? onShuffle;
  final VoidCallback? onShuffleOptions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Row(
      children: [
        if (hasShuffle) ...[
          _button(
            context,
            label: l10n.shuffleTitle,
            size: _shuffleSize,
            radius: SoftButtonSizes.radius,
            color: colors.secondaryContainer,
            icon: Icon(
              AppIcons.shuffle,
              size: SoftButtonSizes.icon,
              color: colors.onSecondaryContainer,
            ),
            onTap: onShuffle,
            onLongPress: onShuffleOptions,
            longPressHint: l10n.shuffleMoreWays,
          ),
          const SizedBox(width: _gap),
        ],
        _button(
          context,
          label: l10n.play,
          size: playSize,
          radius: _playRadius,
          color: colors.primary,
          icon: Icon(AppIcons.playArrow, fill: 1, size: _playIcon, color: colors.onPrimary),
          onTap: onPlay,
        ),
      ],
    );
  }

  Widget _button(
    BuildContext context, {
    required String label,
    required double size,
    required double radius,
    required Color color,
    required Widget icon,
    required VoidCallback? onTap,
    VoidCallback? onLongPress,
    String? longPressHint,
  }) {
    final corners = BorderRadius.circular(radius);
    final button = MergeSemantics(
      child: Semantics(
        button: true,
        enabled: onTap != null,
        label: label,
        onLongPressHint: onLongPress == null ? null : longPressHint,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: corners,
            boxShadow: context.appColors.shadows,
          ),
          child: Pressable(
            onTap: onTap,
            onLongPress: onLongPress,
            borderRadius: corners,
            child: SizedBox.square(
              dimension: size,
              child: Center(child: icon),
            ),
          ),
        ),
      ),
    );
    if (onTap != null) return button;
    // On the page's colour, so the edge of the picture does not show through.
    return DecoratedBox(
      decoration: BoxDecoration(color: context.colors.surface, borderRadius: corners),
      child: Opacity(opacity: _offOpacity, child: button),
    );
  }
}
