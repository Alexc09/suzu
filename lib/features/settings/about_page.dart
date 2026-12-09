import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/wordmark_slot.dart';

import 'credits.dart';
import 'developer_options_page.dart';
import 'open_source_sheet.dart';
import 'settings_page.dart';
import 'settings_ports.dart';
import 'whats_new/promise_card.dart';
import 'whats_new/whats_new.dart';
import 'whats_new/whats_new_page.dart';
import '../../core/widgets/chords_icon.dart';
import '../../core/widgets/settings_group.dart';
import '../../core/widgets/page_bar.dart';

/// About and credits (spec §4.26, design `renderAbout`): the app and its version, "What's new in
/// 1.0" (the newest release's first changes from whats_new.json), the promise card, the credits
/// the model licences require, the libraries (assets/config/credits.json), the bundled fonts'
/// licences and the GPL-3.0 row.
class AboutPage extends ConsumerWidget {
  const AboutPage({super.key});

  static const double _appIconSize = 72;
  static const double _appIconRadius = 22;
  static const double _appGlyphSize = 40;

  /// Changes shown under "What's new in 1.0" (design: 4 lines).
  static const int _newsShown = 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final version = ref.watch(appVersionProvider);
    final libraries = ref.watch(libraryCreditsProvider).value ?? const [];
    final newest = ref.watch(whatsNewProvider).value?.firstOrNull;
    return PageScaffold(
      title: l10n.settingsAbout,
      body: PageListView(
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
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.settingsVersion(version),
                    style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
          if (newest != null) ...[
            SettingsGroup(
              label: l10n.aboutWhatsNewHeader(newest.version),
              children: [
                _NewsList(
                  newest
                      .changesIn(Localizations.localeOf(context).languageCode)
                      .take(_newsShown)
                      .toList(),
                ),
                const _SeeAllNewsRow(),
              ],
            ),
            const PromiseCard(),
          ],
          SettingsGroup(
            label: l10n.settingsCreditsHeader,
            children: [
              OptionRow(
                icon: AppIcons.graphicEq,
                title: l10n.settingsCreditEssentiaModels,
                subtitle: l10n.settingsCreditEssentiaModelsText,
              ),
              OptionRow(
                icon: AppIcons.piano,
                title: l10n.settingsCreditInstruments,
                subtitle: l10n.settingsCreditInstrumentsText,
              ),
              OptionRow(
                icon: AppIcons.speed,
                title: l10n.settingsCreditEssentiaLibrary,
                subtitle: l10n.settingsCreditEssentiaLibraryText,
              ),
              OptionRow(
                icon: AppIcons.translate,
                title: l10n.settingsCreditWhisper,
                subtitle: l10n.settingsCreditWhisperText,
              ),
              OptionRow(
                tileChild: const ChordsIcon(),
                title: l10n.settingsCreditChordMini,
                subtitle: l10n.settingsCreditChordMiniText,
              ),
              OptionRow(
                tileChild: const ChordsIcon(),
                title: l10n.settingsCreditTsumugi,
                subtitle: l10n.settingsCreditTsumugiText,
              ),
              OptionRow(
                icon: AppIcons.lyrics,
                title: l10n.settingsCreditLrclib,
                subtitle: l10n.settingsCreditLrclibText,
              ),
              OptionRow(
                icon: AppIcons.headphones,
                title: l10n.aboutCreditAutoEq,
                subtitle: l10n.aboutCreditAutoEqText,
              ),
            ],
          ),
          if (libraries.isNotEmpty)
            SettingsGroup(
              label: l10n.settingsLibrariesHeader,
              children: [
                for (final library in libraries)
                  OptionRow(
                    icon: AppIcons.codeIcon,
                    title: library.name,
                    subtitle: licenceName(l10n, library.licence),
                  ),
              ],
            ),
          SettingsGroup(
            label: l10n.settingsFontsHeader,
            children: [
              OptionRow(
                icon: AppIcons.titleIcon,
                title: l10n.settingsFontFigtree,
                subtitle: l10n.settingsLicenceOfl,
              ),
              OptionRow(
                icon: AppIcons.titleIcon,
                title: l10n.settingsFontRobotoFlex,
                subtitle: l10n.settingsLicenceOfl,
              ),
              OptionRow(
                icon: AppIcons.styleIcon,
                title: l10n.settingsIconsMaterialSymbols,
                subtitle: l10n.settingsLicenceApache,
              ),
              OptionRow(
                icon: AppIcons.description,
                title: l10n.settingsAllLicences,
                trailing: Icon(AppIcons.chevronRight, color: colors.onSurfaceVariant),
                onTap: () => _openLicences(context),
              ),
            ],
          ),
          SettingsGroup(
            label: '',
            children: [
              OptionRow(
                icon: AppIcons.codeIcon,
                title: l10n.settingsOpenSourceTitle,
                subtitle: l10n.settingsOpenSourceRowSubtitle,
                trailing: Icon(AppIcons.chevronRight, color: colors.onSurfaceVariant),
                onTap: () => showOpenSourceSheet(context),
              ),
              OptionRow(
                icon: AppIcons.science,
                title: l10n.developerOptionsTitle,
                subtitle: l10n.developerOptionsIntro,
                trailing: Icon(AppIcons.chevronRight, color: colors.onSurfaceVariant),
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute<void>(builder: (_) => const DeveloperOptionsPage())),
              ),
            ],
          ),
          const EssentiaCredit(),
        ],
      ),
    );
  }
}

/// The newest release's first changes as a bullet list (design `.stg-news ul`,
/// tonal-settings.css:67-68): padding 14 20 14 36, 14/20, 8 between lines.
class _NewsList extends StatelessWidget {
  const _NewsList(this.changes);

  final List<String> changes;

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(20, 14, 20, 14);
  static const double _bulletWidth = 16;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurface);
    return Padding(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, change) in changes.indexed)
            Padding(
              padding: EdgeInsets.only(top: index == 0 ? 0 : AppSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: _bulletWidth,
                    child: ExcludeSemantics(child: Text('•', style: style)),
                  ),
                  Expanded(child: Text(change, style: style)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// "See everything that’s new" (design `stg-more`): `primary` 600 text and a chevron.
class _SeeAllNewsRow extends StatelessWidget {
  const _SeeAllNewsRow();

  static const double _minHeight = 64;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      onTap: () =>
          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const WhatsNewPage())),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _minHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  AppLocalizations.of(context).aboutWhatsNewSeeAll,
                  style: context.appText.rowTitle.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Icon(AppIcons.chevronRight, color: colors.onSurfaceVariant),
            ],
          ),
        ),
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
  CreditLicence.isc => l10n.settingsLicenceIsc,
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
