import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/widgets/min_touch_target.dart';
import '../../data/chords/known_progressions.dart';
import '../song_lists/filter_parts.dart' show SteadyFilterChip;

/// "All" and the genres above the list of the page "Chord progressions": the chips of Filter songs in a
/// row that scrolls sideways. Several genres can be on; "All" is on while none is.
class GenreButtons extends StatelessWidget {
  const GenreButtons({super.key, required this.picked, required this.onChanged});

  final Set<ProgressionGroup> picked;
  final ValueChanged<Set<ProgressionGroup>> onChanged;

  /// With the 32 high chips it makes room for touches of 48.
  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.listSide,
    vertical: AppSpacing.sm,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: l10n.progressionsPageGenres,
      child: MinTouchTargetArea(
        child: SingleChildScrollView(
          // Keeps its place while the page is scrolled down.
          key: const PageStorageKey('progressionGenres'),
          scrollDirection: Axis.horizontal,
          padding: _padding,
          child: Row(
            spacing: AppSpacing.sm,
            children: [
              SteadyFilterChip(
                label: l10n.progressionsPageAllGenres,
                isSelected: picked.isEmpty,
                onSelected: () => onChanged(const {}),
              ),
              for (final group in ProgressionGroup.values)
                SteadyFilterChip(
                  label: l10n.progressionsPageGroup(group.name),
                  isSelected: picked.contains(group),
                  onSelected: () => onChanged(
                    picked.contains(group) ? picked.difference({group}) : {...picked, group},
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
