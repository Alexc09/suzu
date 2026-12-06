import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_color_theme.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';

import 'app_language_page.dart';
import 'app_languages.dart';
import 'app_settings_view_model.dart';
import 'theme_sheet.dart';
import '../../core/widgets/settings_group.dart';

/// Settings › Look: the Theme row (opens the Theme sheet), the colour theme tiles and the App
/// language row.
class LookSection extends ConsumerWidget {
  const LookSection({super.key});

  static const double _labelSize = 14;

  /// Above this scaled label size (about 130% text), the theme choices stack.
  static const double _maxSideBySideLabelSize = 18;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = ref.watch(appSettingsProvider.select((s) => s.theme));
    final colorTheme = ref.watch(appSettingsProvider.select((s) => s.colorTheme));
    final appLanguage = pickedAppLanguage(
      ref.watch(appSettingsProvider.select((s) => s.appLanguage)),
    );
    final settings = ref.read(appSettingsProvider.notifier);
    return SettingsGroup(
      label: l10n.settingsGroupLook,
      children: [
        SettingsRow(
          icon: AppIcons.contrast,
          title: l10n.settingsTheme,
          subtitle: themeChoiceSummary(l10n, theme, MediaQuery.platformBrightnessOf(context)),
          trailing: _chevron(context),
          onTap: () async {
            final picked = await showThemeSheet(context, current: theme, colorTheme: colorTheme);
            if (picked != null) settings.setTheme(picked);
          },
        ),
        SettingsRow(
          icon: AppIcons.palette,
          title: l10n.settingsColourTheme,
          subtitle: colorThemeNote(l10n, colorTheme),
          below: LayoutBuilder(
            builder: (context, constraints) {
              final isLargeText =
                  MediaQuery.textScalerOf(context).scale(_labelSize) > _maxSideBySideLabelSize;
              final columns = isLargeText ? 2 : AppColorTheme.values.length;
              final tileWidth = (constraints.maxWidth - AppSpacing.sm * (columns - 1)) / columns;
              return Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final theme in AppColorTheme.values)
                    SizedBox(
                      width: tileWidth,
                      child: _ColourThemeTile(
                        colorTheme: theme,
                        isSelected: theme == colorTheme,
                        onTap: () => _pickColourTheme(context, ref, from: colorTheme, to: theme),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        SettingsRow(
          icon: AppIcons.translate,
          title: l10n.settingsAppLanguage,
          subtitle: appLanguage == null
              ? l10n.settingsAppLanguagePhone(
                  ownLanguageName(phoneAppLanguage(View.of(context).platformDispatcher.locales)),
                )
              : ownLanguageName(appLanguage),
          trailing: _chevron(context),
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const AppLanguagePage())),
        ),
      ],
    );
  }

  Widget _chevron(BuildContext context) =>
      Icon(AppIcons.chevronRight, color: context.colors.onSurfaceVariant);

  void _pickColourTheme(
    BuildContext context,
    WidgetRef ref, {
    required AppColorTheme from,
    required AppColorTheme to,
  }) {
    if (from == to) return;
    final settings = ref.read(appSettingsProvider.notifier);
    settings.setColorTheme(to);
    final l10n = AppLocalizations.of(context);
    showAppSnackBar(
      context,
      message: l10n.settingsColourThemeOn(colorThemeName(l10n, to)),
      onUndo: () => settings.setColorTheme(from),
    );
  }
}

String colorThemeName(AppLocalizations l10n, AppColorTheme theme) => switch (theme) {
  AppColorTheme.tonal => l10n.settingsColourThemeTonal,
  AppColorTheme.candy => l10n.settingsColourThemeCandy,
  AppColorTheme.sky => l10n.settingsColourThemeSky,
  AppColorTheme.cloud => l10n.settingsColourThemeCloud,
};

String colorThemeNote(AppLocalizations l10n, AppColorTheme theme) => switch (theme) {
  AppColorTheme.tonal => l10n.settingsColourThemeTonalNote,
  AppColorTheme.candy => l10n.settingsColourThemeCandyNote,
  AppColorTheme.sky => l10n.settingsColourThemeSkyNote,
  AppColorTheme.cloud => l10n.settingsColourThemeCloudNote,
};

/// A colour theme tile (spec §2): a 64 × 40 swatch strip of the theme's own colours and its
/// name; the chosen one has a 2 dp `primary` border and a check on the swatch.
class _ColourThemeTile extends StatelessWidget {
  const _ColourThemeTile({required this.colorTheme, required this.isSelected, required this.onTap});

  final AppColorTheme colorTheme;
  final bool isSelected;
  final VoidCallback onTap;

  static const double _radius = 14;
  static const double _swatchHeight = 40;
  static const double _swatchRadius = 8;
  static const double _padding = 6;
  static const double _checkPadding = 2;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final palette = colorTheme.palette(Theme.of(context).brightness);
    final swatches = [
      palette.primary,
      palette.secondaryContainer,
      palette.surfaceContainerHigh,
      palette.miniPlayerBackground,
    ];
    final shape = RoundedRectangleBorder(
      borderRadius: const BorderRadius.all(Radius.circular(_radius)),
      side: isSelected
          ? BorderSide(color: colors.primary, width: 2)
          : BorderSide(color: colors.outlineVariant),
    );
    return Semantics(
      button: true,
      selected: isSelected,
      label: colorThemeName(l10n, colorTheme),
      excludeSemantics: true,
      child: Material(
        shape: shape,
        clipBehavior: Clip.antiAlias,
        color: colors.surface,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(_padding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.all(Radius.circular(_swatchRadius)),
                  child: SizedBox(
                    height: _swatchHeight,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final color in swatches) Expanded(child: ColoredBox(color: color)),
                          ],
                        ),
                        // On the swatch, not beside the name: there it pushed "Candy" onto
                        // two lines on a 411 dp wide phone (2026-12-06).
                        if (isSelected)
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: colors.surface,
                              shape: BoxShape.circle,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(_checkPadding),
                              child: Icon(
                                AppIcons.check,
                                size: AppSpacing.lg,
                                color: colors.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                // One line always: a name too long for the tile (a translation, big text)
                // shrinks to fit instead of wrapping.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    colorThemeName(l10n, colorTheme),
                    maxLines: 1,
                    style: context.appText.rowSubtitle.copyWith(
                      color: colors.onSurface,
                      fontWeight: isSelected ? FontWeight.w600 : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
