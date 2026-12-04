import 'package:flutter/material.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';

/// The "Fixed by you" mark (spec §2): a `primary` badge with a done icon,
/// then "AI said: K-pop" and an "Undo" button that goes back to the AI's
/// guess. Song info shows it on a fixed tag row; the "Wrong tag?" sheet
/// shows it in its "The AI guessed" block.
class FixedByYouMark extends StatelessWidget {
  const FixedByYouMark({super.key, required this.aiSaid, required this.onUndo});

  /// What the AI guessed, worded as the tag row shows it ("K-pop").
  final String aiSaid;
  final VoidCallback onUndo;

  static const double _badgeHeight = 24;
  static const double _badgeRadius = 6;
  static const double _badgeIconSize = 16;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final note = context.appText.note;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      children: [
        Container(
          constraints: const BoxConstraints(minHeight: _badgeHeight),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(_badgeRadius),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                AppIcons.done,
                size: _badgeIconSize,
                color: colors.onPrimary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                l10n.tagFixFixedByYou,
                style: note.copyWith(
                  color: colors.onPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        Text(
          l10n.tagFixAiSaid(aiSaid),
          style: note.copyWith(color: colors.onSurfaceVariant),
        ),
        TextButton(onPressed: onUndo, child: Text(l10n.undo)),
      ],
    );
  }
}
