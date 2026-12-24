import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A centred empty or problem state (spec §2): icon 40 in `primary`, a title, muted text and
/// optional buttons (for example [PillButton]s), stacked one under the other at their own width,
/// 20 apart (or in a wrapping row, see [wrapsActions]) (design `.empty` is a centred grid; `.empty .pill-btn { margin-top: 12px }` + gap 8).
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    this.title,
    this.message,
    this.actions = const [],
    this.padding = defaultPadding,
    this.actionsGap = defaultActionsGap,
    this.wrapsActions = false,
    this.messageStyle,
    this.messageMaxWidth = double.infinity,
  });

  final IconData icon;

  /// Null when the sheet's own title says it.
  final String? title;
  final String? message;
  final List<Widget> actions;

  /// Design `.empty { padding: 48px 32px }`; a screen may set its own (Search uses 40 28 16).
  final EdgeInsetsGeometry padding;

  /// The space above the buttons: above each one when stacked, once above the row when
  /// [wrapsActions] (Search and Queue use 16).
  final double actionsGap;

  /// Puts the buttons side by side, centred and wrapping to the next line, 8 apart (design
  /// `.ss-empty-acts`), instead of one under the other.
  final bool wrapsActions;

  /// Null is 14 on 20; Search uses 16 on 20.
  final TextStyle? messageStyle;
  final double messageMaxWidth;

  static const EdgeInsets defaultPadding = EdgeInsets.symmetric(horizontal: 32, vertical: 48);

  static const double _iconSize = 40;

  /// Gap 8 + the button's margin-top 12, above each button.
  static const double defaultActionsGap = 20;

  static const double _wrapSpacing = 8;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: _iconSize, color: colors.primary),
          const SizedBox(height: 12),
          if (title != null)
            Semantics(
              header: true,
              child: Text(
                title!,
                textAlign: TextAlign.center,
                style: context.appText.emptyStateTitle.copyWith(color: colors.onSurface),
              ),
            ),
          if (message != null) ...[
            if (title != null) const SizedBox(height: 8),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: messageMaxWidth),
              child: Text(
                message!,
                textAlign: TextAlign.center,
                style: (messageStyle ?? Theme.of(context).textTheme.bodyMedium)?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
          if (wrapsActions && actions.isNotEmpty) ...[
            SizedBox(height: actionsGap),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: _wrapSpacing,
              runSpacing: _wrapSpacing,
              children: actions,
            ),
          ] else
            for (final action in actions) ...[SizedBox(height: actionsGap), action],
        ],
      ),
    );
  }
}
