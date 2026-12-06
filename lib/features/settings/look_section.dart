import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_color_theme.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_typography.dart';
import 'package:music_player/core/widgets/now_playing_style_picker.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';
import 'package:music_player/data/settings/now_playing_style.dart';

import 'app_language_page.dart';
import 'app_languages.dart';
import 'app_settings.dart';
import 'app_settings_view_model.dart';
import 'theme_sheet.dart';
import '../../core/widgets/settings_group.dart';

/// Settings › Look: the Theme row (opens the Theme sheet), the colour theme tiles, Colour source
/// and the App language row.
class LookSection extends ConsumerWidget {
  const LookSection({super.key});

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
        _ColourThemeRow(
          picked: colorTheme,
          onPick: (theme) => _pickColourTheme(context, ref, from: colorTheme, to: theme),
        ),
        _ColourSourceRow(colorTheme: colorTheme),
        SettingsRow(
          icon: AppIcons.smartphone,
          title: l10n.nowPlayingStylePickerTitle,
          subtitle: l10n.settingsNowPlayingStyleNote,
          below: NowPlayingStylePicker(
            picked: ref.watch(nowPlayingStyleProvider),
            onPick: ref.read(nowPlayingStyleProvider.notifier).choose,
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

/// "Colour theme" (design `.srow.col.thm-row`, tonal-themes.css:71-73): the icon, name and
/// note on top, then the four tiles across the whole row (16 to 16), 12 below.
class _ColourThemeRow extends StatelessWidget {
  const _ColourThemeRow({required this.picked, required this.onPick});

  final AppColorTheme picked;
  final ValueChanged<AppColorTheme> onPick;

  static const double _labelSize = 13;

  /// Above this scaled tile label size (about 140% text), the tiles go two per line.
  static const double _maxSideBySideLabelSize = 18;
  static const double _verticalPadding = 10;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: _verticalPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(AppIcons.formatPaint, color: colors.onSurfaceVariant),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.settingsColourTheme,
                      style: context.appText.rowTitle.copyWith(color: colors.onSurface),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      colorThemeNote(l10n, picked),
                      style: context.appText.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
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
                        isSelected: theme == picked,
                        onTap: () => onPick(theme),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// "Colour source" (design `set-colour-source`, tonal-app.js:487-488): Album art or Material You
/// for the Tonal theme; greyed out while a fixed colour theme is on.
class _ColourSourceRow extends ConsumerWidget {
  const _ColourSourceRow({required this.colorTheme});

  final AppColorTheme colorTheme;

  /// Design `[data-palette]:not([data-palette="tonal"]) ... .seg { opacity: .45 }`.
  static const double _offOpacity = 0.45;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final source = ref.watch(appSettingsProvider.select((s) => s.colourSource));
    final isUsed = colorTheme == AppColorTheme.tonal;
    final note = !isUsed
        ? l10n.settingsColourSourceFixedNote(colorThemeName(l10n, colorTheme))
        : switch (source) {
            ColourSource.albumArt => l10n.settingsColourSourceAlbumArtNote,
            ColourSource.materialYou => l10n.settingsColourSourceWallpaperNote,
          };
    return SettingsRow(
      icon: AppIcons.palette,
      title: l10n.settingsColourSource,
      subtitle: note,
      below: Opacity(
        opacity: isUsed ? 1 : _offOpacity,
        child: SegmentedButton<ColourSource>(
          segments: [
            ButtonSegment(
              value: ColourSource.albumArt,
              label: Text(l10n.settingsColourSourceAlbumArt),
            ),
            ButtonSegment(
              value: ColourSource.materialYou,
              label: Text(l10n.settingsColourSourceMaterialYou),
            ),
          ],
          selected: {source},
          showSelectedIcon: true,
          selectedIcon: const Icon(AppIcons.check),
          onSelectionChanged: isUsed
              ? (picked) => ref.read(appSettingsProvider.notifier).setColourSource(picked.single)
              : null,
        ),
      ),
    );
  }
}

/// A colour theme tile (design `.thm`, tonal-themes.css:74-77): padding 8 4 10, gap 8, radius
/// 14, a swatch up to 64 × 40 with radius 10, the name 500 13/1.2. The picked one has a 2 dp
/// `primary` border, a 650 name and a check beside it.
class _ColourThemeTile extends StatelessWidget {
  const _ColourThemeTile({required this.colorTheme, required this.isSelected, required this.onTap});

  final AppColorTheme colorTheme;
  final bool isSelected;
  final VoidCallback onTap;

  static const double _radius = 14;
  static const double _swatchHeight = 40;
  static const double _swatchMaxWidth = 64;
  static const double _swatchRadius = 10;

  /// Design padding 8 4 10 inside a 1 dp border (7 3 9 inside the picked tile's 2 dp border).
  /// Flutter paints the border over the content, so the border's width is added here.
  static const EdgeInsets _padding = EdgeInsets.fromLTRB(5, 9, 5, 11);
  static const double _gap = 8;
  static const double _checkSize = 16;
  static const double _checkGap = 2;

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
            padding: _padding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _swatchMaxWidth),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.all(Radius.circular(_swatchRadius)),
                    child: SizedBox(
                      height: _swatchHeight,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final color in swatches) Expanded(child: ColoredBox(color: color)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: _gap),
                // One line always: a name too long for the tile (a translation, big text)
                // shrinks to fit instead of wrapping.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isSelected) ...[
                        Icon(AppIcons.check, size: _checkSize, color: colors.primary),
                        const SizedBox(width: _checkGap),
                      ],
                      Text(
                        colorThemeName(l10n, colorTheme),
                        maxLines: 1,
                        style: context.appText.rowSubtitle.copyWith(
                          color: colors.onSurface,
                          height: 1.2,
                          fontWeight: isSelected ? AppFontWeights.semiBoldPlus : FontWeight.w500,
                        ),
                      ),
                    ],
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
