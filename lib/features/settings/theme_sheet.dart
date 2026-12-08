import 'package:flutter/material.dart';

import 'package:music_player/core/widgets/option_rows.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_theme_choice.dart';
import '../../core/widgets/bottom_sheet_frame.dart';

/// Opens the Theme sheet. Returns the picked theme, or null when closed.
Future<AppThemeChoice?> showThemeSheet(BuildContext context, {required AppThemeChoice current}) =>
    showAppBottomSheet<AppThemeChoice>(
      context: context,
      builder: (sheetContext) => ThemeSheet(
        current: current,
        onPicked: (choice) => Navigator.of(sheetContext).pop(choice),
      ),
    );

String themeChoiceName(AppLocalizations l10n, AppThemeChoice choice) => switch (choice) {
  AppThemeChoice.system => l10n.settingsThemeSystem,
  AppThemeChoice.light => l10n.settingsThemeLight,
  AppThemeChoice.dark => l10n.settingsThemeDark,
  AppThemeChoice.amoledBlack => l10n.settingsThemeAmoled,
  AppThemeChoice.candy => l10n.settingsThemeCandy,
  AppThemeChoice.sky => l10n.settingsThemeSky,
  AppThemeChoice.cloud => l10n.settingsThemeCloud,
};

/// The row subtitle in Settings › Look: the theme, and for Follow system what it is now.
String themeChoiceSummary(
  AppLocalizations l10n,
  AppThemeChoice choice,
  Brightness phoneBrightness,
) => switch (choice) {
  AppThemeChoice.system =>
    phoneBrightness == Brightness.dark
        ? l10n.settingsThemeSystemNowDark
        : l10n.settingsThemeSystemNowLight,
  _ => themeChoiceName(l10n, choice),
};

/// The Theme sheet: one radio row per theme, each with a strip of its colours. A tap picks at once.
class ThemeSheet extends StatelessWidget {
  const ThemeSheet({super.key, required this.current, required this.onPicked});

  final AppThemeChoice current;
  final ValueChanged<AppThemeChoice> onPicked;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BottomSheetFrame(
      title: l10n.settingsTheme,
      subtitle: l10n.settingsThemeSheetSubtitle,
      child: RadioGroup<AppThemeChoice>(
        groupValue: current,
        onChanged: (choice) {
          if (choice != null) onPicked(choice);
        },
        child: OptionList(
          children: [
            for (final choice in AppThemeChoice.values)
              _ThemeRow(
                choice: choice,
                isPicked: choice == current,
                onTap: () => onPicked(choice),
              ),
          ],
        ),
      ),
    );
  }
}

class _ThemeRow extends StatelessWidget {
  const _ThemeRow({required this.choice, required this.isPicked, required this.onTap});

  final AppThemeChoice choice;
  final bool isPicked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final isPhoneDark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isPicked,
      child: MergeSemantics(
        child: OptionRow(
          mark: Icon(
            isPicked ? AppIcons.radioButtonChecked : AppIcons.radioButtonUnchecked,
            fill: isPicked ? 1 : 0,
            color: isPicked ? colors.primary : colors.onSurfaceVariant,
          ),
          title: themeChoiceName(l10n, choice),
          subtitle: switch (choice) {
            AppThemeChoice.system =>
              isPhoneDark
                  ? l10n.settingsThemeSystemNoteNowDark
                  : l10n.settingsThemeSystemNoteNowLight,
            AppThemeChoice.light || AppThemeChoice.dark => null,
            AppThemeChoice.amoledBlack => l10n.settingsThemeAmoledNote,
            AppThemeChoice.candy => l10n.settingsThemeCandyNote,
            AppThemeChoice.sky => l10n.settingsThemeSkyNote,
            AppThemeChoice.cloud => l10n.settingsThemeCloudNote,
          },
          isPicked: isPicked,
          onTap: onTap,
          trailing: ExcludeSemantics(child: _ThemeSwatch(choice: choice)),
        ),
      ),
    );
  }
}

/// A 64 × 40 strip of the theme's page, card, highlight and main colour; Follow system shows the
/// light theme's above the dark one's.
class _ThemeSwatch extends StatelessWidget {
  const _ThemeSwatch({required this.choice});

  final AppThemeChoice choice;

  static const double _width = 64;
  static const double _height = 40;
  static const BorderRadius _radius = BorderRadius.all(Radius.circular(10));

  @override
  Widget build(BuildContext context) {
    final shown = switch (choice.themeMode) {
      ThemeMode.system => Brightness.values.reversed,
      ThemeMode.light => [Brightness.light],
      ThemeMode.dark => [Brightness.dark],
    };
    return Container(
      width: _width,
      height: _height,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(borderRadius: _radius),
      foregroundDecoration: BoxDecoration(
        borderRadius: _radius,
        border: Border.all(color: context.colors.outlineVariant),
      ),
      child: Column(
        children: [
          for (final brightness in shown) Expanded(child: _strip(choice.palette(brightness))),
        ],
      ),
    );
  }

  Widget _strip(AppPalette palette) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final color in [
        palette.surface,
        palette.surfaceContainerHigh,
        palette.secondaryContainer,
        palette.primary,
      ])
        Expanded(child: ColoredBox(color: color)),
    ],
  );
}
