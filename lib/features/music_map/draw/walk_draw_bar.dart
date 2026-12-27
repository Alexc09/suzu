import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/keeps_its_room.dart';
import '../../../core/widgets/pill_button.dart';
import '../page/map_cards.dart';

/// The glass bar under the town while a walk is drawn: how to draw, the way to a walk without
/// drawing, and Cancel.
class WalkDrawBar extends StatelessWidget {
  const WalkDrawBar({
    super.key,
    required this.canScroll,
    required this.hasTooFewStops,
    required this.onChooseFromList,
    required this.onCancel,
    this.readFirst,
  });

  /// The town is higher than what shows of it: the bar says how to scroll.
  final bool canScroll;

  /// The last line went through fewer than two neighbourhoods.
  final bool hasTooFewStops;

  /// Null hides "Choose from a list".
  final VoidCallback? onChooseFromList;
  final VoidCallback onCancel;

  /// On the first button, to send a screen reader there: it can't draw.
  final Key? readFirst;

  static const _gap = 6.0;

  /// Low, because the bar lies over the town.
  static const _buttonHeight = 44.0;
  static const _buttonLines = 2;

  /// With bigger text than this the two buttons stand under each other.
  static const _mostGrowthInOneRow = 1.15;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cancel = PillButton(
      label: l10n.mapWalkCancel,
      style: PillButtonStyle.outline,
      height: _buttonHeight,
      onPressed: onCancel,
    );
    final chooseFromList = onChooseFromList == null
        ? null
        : PillButton(
            label: l10n.mapDrawChooseFromList,
            icon: AppIcons.formatListBulleted,
            style: PillButtonStyle.tonal,
            height: _buttonHeight,
            maxLines: _buttonLines,
            onPressed: onChooseFromList,
          );
    final isOneRow = MediaQuery.textScalerOf(context).scale(1) <= _mostGrowthInOneRow;
    final first = MergeSemantics(key: readFirst, child: _read(0, chooseFromList ?? cancel));
    final last = chooseFromList == null ? null : _read(2, cancel);
    return Semantics(
      // The order in here is its own, not one among the parts of the page.
      container: true,
      explicitChildNodes: true,
      child: MapBarPane(
        children: [
          _read(1, _hints(l10n)),
          const SizedBox(height: _gap),
          if (isOneRow)
            Row(
              spacing: AppSpacing.sm,
              children: [
                Expanded(child: first),
                ?last,
              ],
            )
          else ...[
            first,
            if (last != null) ...[const SizedBox(height: AppSpacing.sm), last],
          ],
        ],
      ),
    );
  }

  static Widget _read(double place, Widget child) =>
      Semantics(sortKey: OrdinalSortKey(place), child: child);

  /// All hints keep their room, so that the bar has one height.
  Widget _hints(AppLocalizations l10n) => Stack(
    alignment: AlignmentDirectional.centerStart,
    children: [
      KeepsItsRoom(
        isVisible: !hasTooFewStops && !canScroll,
        child: MapBarHint(icon: AppIcons.gesture, text: l10n.mapDrawHint),
      ),
      KeepsItsRoom(
        isVisible: !hasTooFewStops && canScroll,
        child: MapBarHint(icon: AppIcons.gesture, text: l10n.mapDrawScrollHint),
      ),
      KeepsItsRoom(
        isVisible: hasTooFewStops,
        child: Semantics(
          liveRegion: true,
          child: MapBarHint(icon: AppIcons.info, text: l10n.mapDrawTooFewStops, isWarning: true),
        ),
      ),
    ],
  );
}
