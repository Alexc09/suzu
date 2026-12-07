import 'package:flutter/material.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';

/// The inside of the Song info sheet while a tag is being fixed (spec §2 "Bottom sheet"), with a
/// back arrow to Song info before the title and optional buttons pinned at the end. `BottomSheetFrame` has no leading slot yet (screen report), so the
/// handle and head are drawn here with the same sizes.
class WrongTagFrame extends StatelessWidget {
  const WrongTagFrame({
    super.key,
    required this.title,
    required this.onBack,
    required this.child,
    this.subtitle,
    this.footer,
  });

  final String title;
  final String? subtitle;

  /// Back to Song info.
  final VoidCallback onBack;
  final Widget child;

  /// Pinned under [child], so it shows however far the content scrolls.
  final Widget? footer;

  static const double _handleAreaHeight = 36;
  static const double _handleWidth = 32;
  static const double _handleHeight = 4;
  static const double _handleOpacity = 0.6;
  static const double _backButtonLift = 10;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: l10n.sheetDragHandle,
          child: SizedBox(
            height: _handleAreaHeight,
            child: Center(
              child: Container(
                width: _handleWidth,
                height: _handleHeight,
                decoration: BoxDecoration(
                  color: colors.onSurfaceVariant.withValues(alpha: _handleOpacity),
                  borderRadius: BorderRadius.circular(_handleHeight),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.sm, 0, AppSpacing.xl, AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Design `.sty-fixhead > .icon-btn`: moved up 10.
              Transform.translate(
                offset: const Offset(0, -_backButtonLift),
                child: IconButton(
                  tooltip: l10n.tagFixBackToSongInfo,
                  icon: const Icon(AppIcons.arrowBack),
                  onPressed: onBack,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: textTheme.headlineSmall?.copyWith(color: colors.onSurface),
                      ),
                    ),
                    if (subtitle != null) const SizedBox(height: AppSpacing.xs),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: EdgeInsets.only(bottom: footer == null ? AppSpacing.lg + bottomInset : 0),
            child: child,
          ),
        ),
        if (footer != null)
          Padding(
            padding: BottomSheetFrame.footerPadding + EdgeInsets.only(bottom: bottomInset),
            child: footer,
          ),
      ],
    );
  }
}
