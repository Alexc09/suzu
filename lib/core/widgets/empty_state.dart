import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A centred empty or problem state (spec §2): icon 40 in `primary`, a title, muted text and
/// optional buttons (for example [PillButton]s), stacked one under the other at their own width,
/// 20 apart (design `.empty` is a centred grid; `.empty .pill-btn { margin-top: 12px }` + gap 8).
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actions = const [],
    this.padding = defaultPadding,
  });

  final IconData icon;
  final String title;
  final String? message;
  final List<Widget> actions;

  /// Design `.empty { padding: 48px 32px }`; a screen may set its own (Search uses 40 28 16).
  final EdgeInsetsGeometry padding;

  static const EdgeInsets defaultPadding = EdgeInsets.symmetric(horizontal: 32, vertical: 48);

  static const double _iconSize = 40;

  /// Gap 8 + the button's margin-top 12, above each button.
  static const double _buttonGap = 20;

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
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: context.appText.emptyStateTitle.copyWith(color: colors.onSurface),
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: 8),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
          for (final action in actions) ...[const SizedBox(height: _buttonGap), action],
        ],
      ),
    );
  }
}
