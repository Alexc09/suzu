import 'package:flutter/material.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';

/// A Queue group heading (`tonal-queue.css` `.q-group-h`): the title ("Added by you", "Up next",
/// "Then from Late night"), its count line under it ("3 songs · play next"), and an optional
/// text link at the end ("Clear").
class QueueGroupHeading extends StatelessWidget {
  const QueueGroupHeading({
    super.key,
    required this.title,
    required this.count,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String count;
  final String? actionLabel;
  final VoidCallback? onAction;

  static const EdgeInsetsDirectional _padding = EdgeInsetsDirectional.fromSTEB(
    AppSpacing.textSide,
    AppSpacing.lg,
    AppSpacing.sm,
    _bottomPadding,
  );
  static const double _bottomPadding = 6;

  /// `.q-group-h h2`: 700 18/22.5 display.
  static const double _titleSize = 18;
  static const double _titleLineHeight = 22.5;
  static const double _countGap = 2;
  static const EdgeInsets _linkPadding = EdgeInsets.symmetric(horizontal: 14);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final titleStyle = textTheme.titleLarge?.copyWith(
      fontSize: _titleSize,
      height: _titleLineHeight / _titleSize,
      color: colors.onSurface,
    );
    // `.q-group-h small`: 500 13/18 muted.
    final countStyle = context.appText.rowSubtitle.copyWith(
      fontWeight: FontWeight.w500,
      color: colors.onSurfaceVariant,
    );
    return Padding(
      padding: _padding,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: titleStyle),
                  const SizedBox(height: _countGap),
                  Text(count, style: countStyle),
                ],
              ),
            ),
          ),
          if (actionLabel != null) ...[
            const SizedBox(width: AppSpacing.md),
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, AppSizes.minTouchTarget),
                padding: _linkPadding,
                shape: const StadiumBorder(),
                foregroundColor: colors.primary,
                textStyle: textTheme.labelLarge?.copyWith(
                  fontWeight: AppFontWeights.semiBoldPlus,
                  letterSpacing: 0,
                ),
              ),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
