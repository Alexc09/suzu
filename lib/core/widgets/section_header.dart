import 'package:flutter/material.dart';

import '../theme/app_icons.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_theme.dart';
import 'whole_words.dart';

/// A section heading ("Recently played", "Your library"): Figtree 700 20/25, padding
/// 8 top, 12 bottom, 20 sides, with an optional small muted text at the end (spec §2, §1.4).
/// Announced as a header.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.trailing});

  final String title;

  /// Small text at the end, such as a count ("8 songs").
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.textSide, 8, AppSpacing.textSide, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: WholeWords(
                child: Text(title, style: textTheme.titleLarge?.copyWith(color: colors.onSurface)),
              ),
            ),
          ),
          if (trailing != null)
            Text(
              trailing!,
              style: textTheme.labelMedium?.copyWith(fontSize: 13, color: colors.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}

/// A small section heading with an icon ("Favourites", "Most played this month"): Figtree 650
/// 15/20, icon 18 in `primary`, optional count at the end (tonal-app.css `.mini-sec-h`).
class SmallSectionHeader extends StatelessWidget {
  const SmallSectionHeader({
    super.key,
    required this.icon,
    required this.title,
    this.trailing,
    this.isIconFilled = false,
    this.leadsToPage = false,
  });

  final IconData icon;
  final String title;
  final String? trailing;
  final bool isIconFilled;

  /// Shows a › at the end: a tap on the heading opens a page.
  final bool leadsToPage;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.textSide, 12, AppSpacing.textSide, 6),
      child: Row(
        children: [
          Icon(icon, size: 18, fill: isIconFilled ? 1 : 0, color: colors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: textTheme.titleSmall?.copyWith(color: colors.onSurface)),
            ),
          ),
          if (trailing != null)
            Text(trailing!, style: textTheme.labelMedium?.copyWith(color: colors.onSurfaceVariant)),
          if (leadsToPage) Icon(AppIcons.chevronRight, size: 18, color: colors.onSurfaceVariant),
        ],
      ),
    );
  }
}
