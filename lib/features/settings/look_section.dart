import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';

import 'app_language_page.dart';
import 'app_languages.dart';
import 'app_settings_view_model.dart';
import 'theme_sheet.dart';
import '../../core/widgets/settings_group.dart';

/// Settings › Look: the Theme row (opens the Theme sheet), the "Colours follow the song" switch and
/// the App language row.
class LookSection extends ConsumerWidget {
  const LookSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = ref.watch(appSettingsProvider.select((s) => s.theme));
    final doColoursFollowSong = ref.watch(
      appSettingsProvider.select((s) => s.doColoursFollowSong),
    );
    final appLanguage = pickedAppLanguage(
      ref.watch(appSettingsProvider.select((s) => s.appLanguage)),
    );
    final settings = ref.read(appSettingsProvider.notifier);
    return SettingsGroup(
      label: l10n.settingsGroupLook,
      children: [
        OptionRow(
          icon: AppIcons.palette,
          title: l10n.settingsTheme,
          subtitle: themeChoiceSummary(l10n, theme, MediaQuery.platformBrightnessOf(context)),
          trailing: _chevron(context),
          onTap: () => showThemeSheet(context),
        ),
        SettingsSwitchRow(
          icon: AppIcons.album,
          title: l10n.settingsColoursFollowSong,
          subtitle: switch (theme) {
            _ when !doColoursFollowSong => l10n.settingsColoursFollowSongNoteOff,
            AppThemeChoice.candy ||
            AppThemeChoice.sky ||
            AppThemeChoice.cloud => l10n.settingsColoursFollowSongNotePastel,
            _ => l10n.settingsColoursFollowSongNote,
          },
          value: doColoursFollowSong,
          onChanged: settings.setColoursFollowSong,
        ),
        OptionRow(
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
}
