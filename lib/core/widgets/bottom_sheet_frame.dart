import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../glass/glass.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_icons.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import 'app_sheet_route.dart';
import 'balanced_text.dart';
import 'even_button_row.dart';
import 'min_touch_target.dart';
import 'sheet_layout.dart';
import 'sheet_message.dart';
import 'sheet_lock.dart';
import 'whole_words.dart';

/// The inside of every sheet (spec §2 "Bottom sheet"): a 32 × 4 drag handle in a 36 high area,
/// a title with a short muted subtitle, then [child]. The sheet itself, its glass and its place
/// come from [showAppBottomSheet].
class BottomSheetFrame extends StatelessWidget {
  const BottomSheetFrame({
    super.key,
    required this.title,
    this.titleAction,
    required this.child,
    this.subtitle,
    this.pinned,
    this.footer,
    this.keepsEndInView = false,
    this.subtitleMaxLines,
    this.isSubtitleProminent = false,
    this.isSubtitleBalanced = false,
  });

  final String title;

  /// Right after the title: a [SheetInfoButton].
  final Widget? titleAction;
  final String? subtitle;

  /// How many lines the subtitle may take before "…" at the normal text size. Null: all it needs.
  final int? subtitleMaxLines;

  /// A longer intro in the normal text colour at 14 / 20 instead of the muted 13 / 18 (design
  /// `.sty-simp`, Fix similar songs: 4 lines).
  final bool isSubtitleProminent;

  /// The whole subtitle over lines of about the same length, so no single word sits alone.
  final bool isSubtitleBalanced;

  /// Stays between the title and the scrolling content (a search field).
  final Widget? pinned;

  /// The sheet's content. Scrolls when it is taller than the space left.
  final Widget child;

  /// The sheet's action buttons ("Done", "Save"), pinned under [child] so they always show,
  /// however far the content scrolls (review R1-D04); the content fades out above them. Usually a [SheetActions] row.
  final Widget? footer;

  /// For a short form (a name field and its buttons). See [SheetLayout.keepsEndInView].
  final bool keepsEndInView;

  @override
  Widget build(BuildContext context) => SheetLayout(
    head: SheetHead(
      title: title,
      titleAction: titleAction,
      subtitle: subtitle,
      subtitleMaxLines: subtitleMaxLines,
      isSubtitleProminent: isSubtitleProminent,
      isSubtitleBalanced: isSubtitleBalanced,
    ),
    pinned: pinned,
    footer: footer,
    keepsEndInView: keepsEndInView,
    child: child,
  );
}

/// The drag handle, the title and the subtitle of a [BottomSheetFrame], for a sheet that lays itself
/// out.
class SheetHead extends StatelessWidget {
  const SheetHead({
    super.key,
    required this.title,
    this.titleAction,
    this.subtitle,
    this.subtitleMaxLines,
    this.isSubtitleProminent = false,
    this.isSubtitleBalanced = false,
  });

  final String title;

  /// See [BottomSheetFrame.titleAction].
  final Widget? titleAction;
  final String? subtitle;

  /// See [BottomSheetFrame.subtitleMaxLines].
  final int? subtitleMaxLines;

  /// See [BottomSheetFrame.isSubtitleProminent].
  final bool isSubtitleProminent;

  /// See [BottomSheetFrame.isSubtitleBalanced].
  final bool isSubtitleBalanced;

  static const double _handleAreaHeight = 36;
  static const double _handleWidth = 32;
  static const double _handleHeight = 4;
  static const double _handleOpacity = 0.45;
  static const double _titleActionGap = 2;

  @override
  Widget build(BuildContext context) => MinTouchTargetArea(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [_handle(context), _header(context)],
    ),
  );

  Widget _handle(BuildContext context) => Semantics(
    label: AppLocalizations.of(context).sheetDragHandle,
    child: SizedBox(
      height: _handleAreaHeight,
      child: Center(
        child: Container(
          width: _handleWidth,
          height: _handleHeight,
          decoration: BoxDecoration(
            color: context.colors.onSurface.withValues(alpha: _handleOpacity),
            borderRadius: BorderRadius.circular(_handleHeight),
          ),
        ),
      ),
    ),
  );

  Widget _header(BuildContext context) {
    final colors = context.colors;
    // The design counts its lines at the normal text size.
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) > 1;
    final maxLines = isLargeText ? null : subtitleMaxLines;
    final subtitleStyle = isSubtitleProminent
        ? Theme.of(context).textTheme.bodyMedium!.copyWith(color: colors.onSurface)
        : context.appText.note.copyWith(color: colors.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            spacing: _titleActionGap,
            children: [
              Flexible(
                child: Semantics(
                  header: true,
                  child: WholeWords(
                    child: Text(
                      title,
                      style: Theme.of(
                        context,
                      ).textTheme.headlineSmall?.copyWith(color: colors.onSurface),
                    ),
                  ),
                ),
              ),
              ?titleAction,
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            if (isSubtitleBalanced)
              BalancedText(subtitle!, style: subtitleStyle)
            else
              WholeWords(
                isOn: isLargeText,
                child: Text(
                  subtitle!,
                  maxLines: maxLines,
                  overflow: maxLines == null ? null : TextOverflow.ellipsis,
                  style: subtitleStyle,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// ⓘ beside a sheet's title (design tonal-progs.css `.pi-btn`): 40 wide, as high as the title's line, so
/// it moves nothing; touches count 48 by 48.
class SheetInfoButton extends StatelessWidget {
  const SheetInfoButton({super.key, required this.label, required this.onPressed});

  /// For the screen reader.
  final String label;
  final VoidCallback onPressed;

  static const double _width = 40;
  static const double _height = 28;
  static const double _iconSize = 20;

  @override
  Widget build(BuildContext context) => MinTouchTarget(
    child: IconButton(
      tooltip: label,
      onPressed: onPressed,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: _width, height: _height),
      style: IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
      icon: Icon(AppIcons.info, size: _iconSize, color: context.colors.onSurfaceVariant),
    ),
  );
}

/// A sheet's action buttons (design `.sheet-actions .pill-btn { flex: 1 }`): every button gets
/// an equal share of the row, [gap] apart (8, or 12 on the Settings sheets). One button fills the
/// row. Give it to [BottomSheetFrame.footer], which adds the 16 16 4 padding.
class SheetActions extends StatelessWidget {
  const SheetActions({super.key, required this.children, this.gap = AppSpacing.sm});

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) => EvenButtonRow(gap: gap, children: children);
}

/// How much of the screen a sheet may take.
enum SheetSize {
  normal,

  /// EQ & FX: a little higher, and in landscape as wide as the screen, with two columns.
  large;

  static const double _largeHeight = 0.9;
  static const double _largeLandscapeHeight = 0.92;

  double maxHeightOn(Size screen) =>
      screen.height *
      switch (this) {
        normal => AppSizes.sheetMaxHeightFraction,
        large => screen.width > screen.height ? _largeLandscapeHeight : _largeHeight,
      };

  double maxWidthOn(Size screen) => this == large && screen.width > screen.height
      ? double.infinity
      : _SheetPlace.maxWidth + 2 * _SheetPlace.margin;
}

/// Opens a sheet: a piece of glass [_SheetPlace.margin] from the screen's edges, at most 86% of the
/// screen high (or as [size] says), over the dimmed page. Drag down or tap the dimmed page to close (Flutter's own
/// thresholds, close to the prototype's 110 dp / 0.5 dp/ms), unless a [SheetLock] in it says no. Use no other way to open a sheet.
/// Clears the snackbar first (also one over the sheet below), so it never covers the sheet (design
/// 2026-12-05).
///
/// The sheet opens on the app's top navigator, so it covers the mini player and the bottom
/// navigation instead of sliding under them (review R1-D01). The height limit follows the screen,
/// so it stays right after a rotation. It has the app's own colours: from [context] Flutter would take
/// a copy of the page's or the sheet's below, which stays light when the phone turns dark.
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  SheetSize size = SheetSize.normal,
}) {
  ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
  SheetMessageScope.maybeOf(context)?.hide();
  final navigator = Navigator.of(context, rootNavigator: true);
  final material = MaterialLocalizations.of(context);
  return navigator.push(
    AppSheetRoute<T>(
      capturedThemes: InheritedTheme.capture(from: navigator.context, to: navigator.context),
      barrierLabel: AppLocalizations.of(context).close,
      barrierOnTapHint: material.scrimOnTapHint(material.bottomSheetLabel),
      modalBarrierColor: Theme.of(navigator.context).bottomSheetTheme.modalBarrierColor,
      sheetAnimationStyle: AnimationStyle(
        duration: AppMotion.standard.settleDuration,
        reverseDuration: AppMotion.standard.settleDuration,
        curve: AppMotion.standard.curve,
        reverseCurve: AppMotion.standard.curve.flipped,
      ),
      builder: (_) => SheetLockArea(
        child: _SheetPlace(size: size, builder: builder),
      ),
    ),
  );
}

/// The glass of a sheet and its place on the screen.
///
/// Every sheet rises above the keyboard (review R2-G01): the keyboard's height is added under the
/// sheet here, once, and removed from the sheet's own [MediaQuery], so a sheet never adds it twice.
/// The bottom padding of that [MediaQuery] is the space the sheet's content keeps from the glass's
/// lower edge.
class _SheetPlace extends StatelessWidget {
  const _SheetPlace({required this.size, required this.builder});

  final SheetSize size;
  final WidgetBuilder builder;

  static const double margin = 8;

  /// In landscape, the sheet stands in the middle.
  static const double maxWidth = 640;

  static const double _bottomPadding = 12;

  /// Grey words are darker here, because the glass lets the page through.
  static const double _mutedTextShare = 0.8;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    // The glass may lie behind the gesture bar; the last row and the buttons stay clear of it, and
    // of the three buttons of older phones.
    final bottomPadding = math.max(
      _bottomPadding,
      media.padding.bottom - margin - SheetLayout.bodyBottom,
    );
    return Container(
      constraints: BoxConstraints(maxWidth: size.maxWidthOn(media.size)),
      padding: EdgeInsets.fromLTRB(margin, 0, margin, margin + media.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: size.maxHeightOn(media.size)),
        child: GlassPane(
          kind: GlassKind.sheet,
          child: MediaQuery(
            data: media.copyWith(
              padding: media.padding.copyWith(bottom: bottomPadding),
              viewInsets: media.viewInsets.copyWith(bottom: 0),
            ),
            child: Theme(
              data: theme.copyWith(
                colorScheme: colors.copyWith(
                  onSurfaceVariant: Color.lerp(colors.surface, colors.onSurface, _mutedTextShare),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(GlassKind.sheet.radius),
                child: Builder(builder: builder),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
