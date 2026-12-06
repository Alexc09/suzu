import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_theme.dart';

/// The inside of every sheet (spec §2 "Bottom sheet"): a 32 × 4 drag handle in a 36 high area,
/// a title with a 1–2 line muted subtitle, then [child]. The sheet's shape and colour come from
/// the theme; open it with [showAppBottomSheet].
class BottomSheetFrame extends StatelessWidget {
  const BottomSheetFrame({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.footer,
    this.keepsEndInView = false,
  });

  final String title;
  final String? subtitle;

  /// The sheet's content. Scrolls when it is taller than the space left.
  final Widget child;

  /// The sheet's action buttons ("Done", "Save"), pinned under [child] so they always show,
  /// however far the content scrolls (review R1-D04).
  final Widget? footer;

  /// For a short form (a name field and its buttons): the whole sheet scrolls as one, and when
  /// it is too short for everything (landscape with the keyboard up) the end of the form stays
  /// in view and the title scrolls away above it (review R3-A01).
  final bool keepsEndInView;

  static const double _handleAreaHeight = 36;
  static const double _handleWidth = 32;
  static const double _handleHeight = 4;
  static const double _handleOpacity = 0.6;

  @override
  Widget build(BuildContext context) {
    final handle = _handle(context);
    final header = _header(context);
    final pinnedFooter = footer == null
        ? null
        : Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.sm,
              AppSpacing.xl,
              AppSpacing.lg,
            ),
            child: footer,
          );
    const contentPadding = EdgeInsets.only(bottom: AppSpacing.lg);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: keepsEndInView
          // Reversed, so the scroll starts at the end: the field and its buttons.
          ? SingleChildScrollView(
              reverse: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  handle,
                  header,
                  Padding(padding: contentPadding, child: child),
                  ?pinnedFooter,
                ],
              ),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                handle,
                header,
                Flexible(
                  child: SingleChildScrollView(padding: contentPadding, child: child),
                ),
                ?pinnedFooter,
              ],
            ),
    );
  }

  Widget _handle(BuildContext context) => Semantics(
    label: AppLocalizations.of(context).sheetDragHandle,
    child: SizedBox(
      height: _handleAreaHeight,
      child: Center(
        child: Container(
          width: _handleWidth,
          height: _handleHeight,
          decoration: BoxDecoration(
            color: context.colors.onSurfaceVariant.withValues(alpha: _handleOpacity),
            borderRadius: BorderRadius.circular(_handleHeight),
          ),
        ),
      ),
    ),
  );

  Widget _header(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: colors.onSurface),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }
}

/// Opens a sheet with the design's shape, colour, scrim and 86% height limit. Drag down or tap
/// the scrim to close (Flutter's own thresholds, close to the prototype's 110 dp / 0.5 dp/ms).
/// Clears the snackbar first, so it never covers the sheet (design 2026-12-05).
///
/// The sheet opens on the app's top navigator, so it covers the mini player and the bottom
/// navigation instead of sliding under them (review R1-D01). The height limit follows the screen,
/// so it stays right after a rotation.
///
/// Every sheet rises above the keyboard (review R2-G01): the keyboard's height is added under the
/// sheet here, once, and removed from the sheet's own [MediaQuery], so a sheet never adds it twice.
Future<T?> showAppBottomSheet<T>({required BuildContext context, required WidgetBuilder builder}) {
  ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: MediaQuery.removeViewInsets(
        context: sheetContext,
        removeBottom: true,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * AppSizes.sheetMaxHeightFraction,
          ),
          child: Builder(builder: builder),
        ),
      ),
    ),
  );
}
