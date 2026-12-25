import 'package:flutter/material.dart';

import '../theme/app_dimensions.dart';
import '../theme/app_theme.dart';
import 'dashed_border.dart';
import 'pill_button.dart';
import 'pressable.dart';
import 'whole_words.dart';

/// Actions never look like the things in a list (design 2026-12-21, "The rule"). A thing (folder,
/// backup, playlist, time) is a row of its card; an action sits outside the card in one of two
/// forms:
/// - [ActionRowButton], in an [ActionRows] block: an action that adds, makes, chooses or brings
///   back ("Add a folder", "New playlist", "Choose a backup file…").
/// - [ListMoreButton]: an action on the list itself ("Show all 75 folders", "Turn off the timer").

/// The block of [ActionRowButton]s under (or above) the card they belong to: 16 from the screen's
/// sides (12 in a sheet), 8 between two rows, 16 below the last one.
class ActionRows extends StatelessWidget {
  const ActionRows({
    super.key,
    required this.children,
    this.isInSheet = false,
    this.top = 0,
    this.bottom = AppSpacing.lg,
  });

  final List<Widget> children;

  /// In a sheet the block sits 12 from its sides, as the sheet's cards.
  final bool isInSheet;
  final double top;
  final double bottom;

  /// Under its card the block starts this far below it: the card above ends with this gap.
  static const double gapToCard = AppSpacing.sm;
  static const double _sheetSide = AppSpacing.md;

  @override
  Widget build(BuildContext context) {
    final side = isInSheet ? _sheetSide : AppSpacing.listSide;
    return Padding(
      padding: EdgeInsets.fromLTRB(side, top, side, bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: children,
      ),
    );
  }
}

/// An action that adds, makes, chooses or brings back: the user's pick, look 1 "Dashed outline"
/// (2026-12-21): no fill, a 1.5 dashed line in the text colour at 40%, the card's radius, at least
/// 56 high; the icon and name in primary, a verb first, and a small muted line under the name only
/// when it helps.
class ActionRowButton extends StatefulWidget {
  const ActionRowButton({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;

  /// The small line under the name ("Like a folder on an SD card"); null leaves it out.
  final String? subtitle;

  /// Null fades the row; [subtitle] then says why.
  final VoidCallback? onTap;

  static const double minHeight = 56;
  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
    vertical: AppSpacing.sm,
  );
  static const double _iconGap = AppSpacing.lg;
  static const double _subtitleGap = 2;
  static const double _lineWidth = 1.5;
  static const double _lineOpacity = 0.4;
  static const double _hoverOpacity = 0.06;
  static const double _disabledOpacity = 0.55;
  static const double _focusRingWidth = 2;
  static const double _focusRingGap = 2;

  @override
  State<ActionRowButton> createState() => _ActionRowButtonState();
}

class _ActionRowButtonState extends State<ActionRowButton> {
  final _focus = FocusNode();
  bool _showsFocusRing = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_updateFocusRing);
    FocusManager.instance.addHighlightModeListener(_onHighlightMode);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_onHighlightMode);
    _focus.dispose();
    super.dispose();
  }

  void _onHighlightMode(FocusHighlightMode _) => _updateFocusRing();

  /// The ring shows for a keyboard's focus only, not after a tap.
  void _updateFocusRing() {
    final shows =
        _focus.hasFocus && FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    if (shows != _showsFocusRing) setState(() => _showsFocusRing = shows);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.appText;
    const radius = AppRadii.cardRadius;
    final subtitle = widget.subtitle;
    final button = Opacity(
      opacity: widget.onTap == null ? ActionRowButton._disabledOpacity : 1,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: DashedRoundedBorder(
            borderRadius: radius,
            side: BorderSide(
              color: colors.onSurface.withValues(alpha: ActionRowButton._lineOpacity),
              width: ActionRowButton._lineWidth,
            ),
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: ActionRowButton.minHeight),
          child: Padding(
            padding: ActionRowButton._padding,
            child: Row(
              children: [
                Icon(widget.icon, color: colors.primary),
                const SizedBox(width: ActionRowButton._iconGap),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WholeWords(
                        child: Text(
                          widget.title,
                          style: text.rowTitle.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: ActionRowButton._subtitleGap),
                        WholeWords(
                          child: Text(
                            subtitle,
                            style: text.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final pressable = Pressable(
      onTap: widget.onTap,
      borderRadius: radius,
      focusNode: _focus,
      // The user wants no press highlight; a mouse gets a light fill.
      overlay: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.hovered)
            ? colors.onSurface.withValues(alpha: ActionRowButton._hoverOpacity)
            : Colors.transparent,
      ),
      child: button,
    );
    const ringOutset = ActionRowButton._focusRingGap + ActionRowButton._focusRingWidth;
    return Semantics(
      button: true,
      // Said only for a row that is off.
      enabled: widget.onTap == null ? false : null,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          pressable,
          if (_showsFocusRing)
            Positioned.fill(
              left: -ringOutset,
              top: -ringOutset,
              right: -ringOutset,
              bottom: -ringOutset,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    border: Border.all(
                      color: colors.primary,
                      width: ActionRowButton._focusRingWidth,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// An action on the list itself ("Show all 12", "Turn off the timer"): the app's small outlined pill
/// under the card, 4 in from the card's edge, 16 above what comes next. This is how "Show all 14
/// styles" looks.
class ListMoreButton extends StatelessWidget {
  const ListMoreButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.isInSheet = false,
    this.top = 0,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool isInSheet;
  final double top;

  static const double _inFromCard = AppSpacing.xs;
  static const double _sheetSide = AppSpacing.md;

  @override
  Widget build(BuildContext context) {
    final side = (isInSheet ? _sheetSide : AppSpacing.listSide) + _inFromCard;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(side, top, side, AppSpacing.lg),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: PillButton(
          style: PillButtonStyle.outline,
          isSmall: true,
          icon: icon,
          label: label,
          onPressed: onPressed,
        ),
      ),
    );
  }
}
