import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/wordmark_slot.dart';

import 'credits.dart';
import 'settings_page.dart';
import 'settings_ports.dart';
import '../../core/widgets/settings_group.dart';

/// About and credits (spec §4.26), milestone 1: the app, its version, GPL-3.0, the credits the
/// model licences require, the libraries (assets/config/credits.json) and the bundled fonts'
/// licences. "What's new" and the promise card come later.
class AboutPage extends ConsumerWidget {
  const AboutPage({super.key});

  static const double _appIconSize = 72;
  static const double _appIconRadius = 22;
  static const double _appGlyphSize = 40;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final version = ref.watch(appVersionProvider);
    final libraries = ref.watch(libraryCreditsProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: AppSizes.topBarHeight,
        title: Text(l10n.settingsAbout, style: context.appText.pageBarTitle),
      ),
      body: ListView(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.xl),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.textSide,
              AppSpacing.md,
              AppSpacing.textSide,
              20,
            ),
            child: Column(
              children: [
                Container(
                  width: _appIconSize,
                  height: _appIconSize,
                  decoration: BoxDecoration(
                    color: colors.primary,
                    borderRadius: BorderRadius.circular(_appIconRadius),
                  ),
                  child: Icon(AppIcons.graphicEq, size: _appGlyphSize, color: colors.onPrimary),
                ),
                const SizedBox(height: AppSpacing.md),
                const WordmarkSlot(),
                if (version != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    l10n.settingsVersion(version),
                    style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
          SettingsGroup(
            label: l10n.settingsOpenSourceTitle,
            children: [SettingsRow(icon: AppIcons.codeIcon, title: l10n.settingsOpenSourceText)],
          ),
          SettingsGroup(
            label: l10n.settingsCreditsHeader,
            children: [
              SettingsRow(
                icon: AppIcons.science,
                title: l10n.settingsCreditEssentiaModels,
                subtitle: l10n.settingsCreditEssentiaModelsText,
              ),
              SettingsRow(
                icon: AppIcons.piano,
                title: l10n.settingsCreditInstruments,
                subtitle: l10n.settingsCreditInstrumentsText,
              ),
              SettingsRow(
                icon: AppIcons.speed,
                title: l10n.settingsCreditEssentiaLibrary,
                subtitle: l10n.settingsCreditEssentiaLibraryText,
              ),
              SettingsRow(
                icon: AppIcons.translate,
                title: l10n.settingsCreditWhisper,
                subtitle: l10n.settingsCreditWhisperText,
              ),
              SettingsRow(
                icon: AppIcons.lyrics,
                title: l10n.settingsCreditLrclib,
                subtitle: l10n.settingsCreditLrclibText,
              ),
            ],
          ),
          if (libraries.isNotEmpty)
            SettingsGroup(
              label: l10n.settingsLibrariesHeader,
              children: [
                for (final library in libraries)
                  SettingsRow(
                    icon: AppIcons.codeIcon,
                    title: library.name,
                    subtitle: licenceName(l10n, library.licence),
                  ),
              ],
            ),
          SettingsGroup(
            label: l10n.settingsFontsHeader,
            children: [
              SettingsRow(
                icon: AppIcons.titleIcon,
                title: l10n.settingsFontFigtree,
                subtitle: l10n.settingsLicenceOfl,
              ),
              SettingsRow(
                icon: AppIcons.titleIcon,
                title: l10n.settingsFontRobotoFlex,
                subtitle: l10n.settingsLicenceOfl,
              ),
              SettingsRow(
                icon: AppIcons.styleIcon,
                title: l10n.settingsIconsMaterialSymbols,
                subtitle: l10n.settingsLicenceApache,
              ),
              SettingsRow(
                icon: AppIcons.description,
                title: l10n.settingsAllLicences,
                trailing: Icon(AppIcons.chevronRight, color: colors.onSurfaceVariant),
                onTap: () => _openLicences(context),
              ),
            ],
          ),
          const EssentiaCredit(),
        ],
      ),
    );
  }
}

/// A licence's shown name.
String licenceName(AppLocalizations l10n, CreditLicence licence) => switch (licence) {
  CreditLicence.mit => l10n.settingsLicenceMit,
  CreditLicence.apache2 => l10n.settingsLicenceApache,
  CreditLicence.bsd3 => l10n.settingsLicenceBsd3,
  CreditLicence.publicDomain => l10n.settingsLicencePublicDomain,
  CreditLicence.agpl3 => l10n.settingsLicenceAgpl3,
  CreditLicence.bsd2 => l10n.settingsLicenceBsd2,
  CreditLicence.mpl2 => l10n.settingsLicenceMpl2,
  CreditLicence.lgpl21 => l10n.settingsLicenceLgpl21,
};

/// Flutter's licence list. In English it uses British spelling ("Licences", "1 licence"),
/// like the rest of the app; other languages keep their own words.
void _openLicences(BuildContext context) {
  final locale = Localizations.localeOf(context);
  final page = locale.languageCode == 'en'
      ? Localizations.override(
          context: context,
          locale: const Locale('en', 'GB'),
          child: const LicensePage(),
        )
      : const LicensePage();
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
}
