import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_color_theme.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_theme_choice.dart';
import '../../core/widgets/bottom_sheet_frame.dart';

/// Opens the Theme sheet (design change 26). Returns the picked choice, or null when closed.
Future<AppThemeChoice?> showThemeSheet(
  BuildContext context, {
  required AppThemeChoice current,
  required AppColorTheme colorTheme,
}) => showAppBottomSheet<AppThemeChoice>(
  context: context,
  builder: (sheetContext) => ThemeSheet(
    current: current,
    colorTheme: colorTheme,
    onPicked: (choice) => Navigator.of(sheetContext).pop(choice),
  ),
);

/// The row subtitle in Settings › Look: the choice, and for Follow system what it is now.
String themeChoiceSummary(
  AppLocalizations l10n,
  AppThemeChoice choice,
  Brightness phoneBrightness,
) => switch (choice) {
  AppThemeChoice.light => l10n.settingsThemeLight,
  AppThemeChoice.dark => l10n.settingsThemeDark,
  AppThemeChoice.amoledBlack => l10n.settingsThemeAmoled,
  AppThemeChoice.system =>
    phoneBrightness == Brightness.dark
        ? l10n.settingsThemeSystemNowDark
        : l10n.settingsThemeSystemNowLight,
};

/// The Theme sheet (prototype `tonal-app.js` `openThemeSheet`): four radio rows, each with a
/// small swatch. A tap picks at once.
class ThemeSheet extends StatelessWidget {
  const ThemeSheet({
    super.key,
    required this.current,
    required this.colorTheme,
    required this.onPicked,
  });

  final AppThemeChoice current;

  /// The swatches use this colour theme's own light and dark backgrounds.
  final AppColorTheme colorTheme;
  final ValueChanged<AppThemeChoice> onPicked;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isPhoneDark =
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    return BottomSheetFrame(
      title: l10n.settingsTheme,
      subtitle: l10n.settingsThemeSheetSubtitle,
      child: RadioGroup<AppThemeChoice>(
        groupValue: current,
        onChanged: (choice) {
          if (choice != null) onPicked(choice);
        },
        child: Column(
          children: [
            for (final choice in AppThemeChoice.values)
              _ThemeRow(
                choice: choice,
                colorTheme: colorTheme,
                title: switch (choice) {
                  AppThemeChoice.light => l10n.settingsThemeLight,
                  AppThemeChoice.dark => l10n.settingsThemeDark,
                  AppThemeChoice.amoledBlack => l10n.settingsThemeAmoled,
                  AppThemeChoice.system => l10n.settingsThemeSystem,
                },
                subtitle: switch (choice) {
                  AppThemeChoice.light || AppThemeChoice.dark => null,
                  AppThemeChoice.amoledBlack => l10n.settingsThemeAmoledNote,
                  AppThemeChoice.system =>
                    isPhoneDark
                        ? l10n.settingsThemeSystemNoteNowDark
                        : l10n.settingsThemeSystemNoteNowLight,
                },
                onTap: () => onPicked(choice),
              ),
          ],
        ),
      ),
    );
  }
}

class _ThemeRow extends StatelessWidget {
  const _ThemeRow({
    required this.choice,
    required this.colorTheme,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final AppThemeChoice choice;
  final AppColorTheme colorTheme;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  static const double _minHeight = 64;
  static const double _verticalPadding = 10;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _minHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: _verticalPadding,
            ),
            child: Row(
              children: [
                Radio<AppThemeChoice>(value: choice),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: context.appText.rowTitle.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: context.appText.rowSubtitle.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                ExcludeSemantics(
                  child: _ThemeSwatch(choice: choice, colorTheme: colorTheme),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A 36 dp rounded square of the theme's page colour (`.th-sw`); Follow system is split
/// light / dark corner to corner.
class _ThemeSwatch extends StatelessWidget {
  const _ThemeSwatch({required this.choice, required this.colorTheme});

  final AppThemeChoice choice;
  final AppColorTheme colorTheme;

  static const double _size = 36;
  static const double _radius = 10;

  @override
  Widget build(BuildContext context) {
    final light = colorTheme.palette(Brightness.light).surface;
    final dark = colorTheme.palette(Brightness.dark);
    final fill = switch (choice) {
      AppThemeChoice.light => light,
      AppThemeChoice.dark => dark.surface,
      AppThemeChoice.amoledBlack => dark.toAmoledBlack().surface,
      AppThemeChoice.system => null,
    };
    return Container(
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        color: fill,
        gradient: fill == null
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [light, light, dark.surface, dark.surface],
                stops: const [0, 0.5, 0.5, 1],
              )
            : null,
        borderRadius: const BorderRadius.all(Radius.circular(_radius)),
        border: Border.all(color: context.colors.outlineVariant),
      ),
    );
  }
}
