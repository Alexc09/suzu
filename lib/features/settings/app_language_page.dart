import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:music_player/core/widgets/option_rows.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/page_bar.dart';
import '../../core/widgets/whole_words.dart';
import 'app_languages.dart';
import 'app_settings_view_model.dart';

/// Settings › Look › App language (design change 27, prototype `tonal-settings.js`
/// `renderLanguage`): "Phone's language" first, then every language the app has, by its own
/// name. The search field shows only once the app has several languages (review R1-C14).
class AppLanguagePage extends ConsumerStatefulWidget {
  const AppLanguagePage({super.key});

  @override
  ConsumerState<AppLanguagePage> createState() => _AppLanguagePageState();
}

class _AppLanguagePageState extends ConsumerState<AppLanguagePage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final picked = pickedAppLanguage(ref.watch(appSettingsProvider.select((s) => s.appLanguage)));
    final settings = ref.read(appSettingsProvider.notifier);
    final phoneLanguage = phoneAppLanguage(View.of(context).platformDispatcher.locales);
    final hasSearch = appLanguages.length >= _searchFromLanguageCount;
    final matches = hasSearch ? matchingAppLanguages(_query, l10n) : appLanguages;
    return PageScaffold(
      title: l10n.settingsAppLanguage,
      body: RadioGroup<String>(
        groupValue: picked?.toLanguageTag() ?? _phoneValue,
        onChanged: (value) =>
            settings.setAppLanguage(value == null || value == _phoneValue ? null : value),
        child: PageListView(
          children: [
            const SizedBox(height: AppSpacing.md),
            OptionList(
              children: [
                _LanguageRow(
                  value: _phoneValue,
                  icon: AppIcons.smartphone,
                  title: l10n.appLanguagePhoneTitle,
                  subtitle: l10n.appLanguagePhoneNote(ownLanguageName(phoneLanguage)),
                ),
              ],
            ),
            if (!hasSearch)
              const SizedBox(height: AppSpacing.lg)
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.listSide,
                  AppSpacing.md,
                  AppSpacing.listSide,
                  AppSpacing.md,
                ),
                child: TextField(
                  onChanged: (query) => setState(() => _query = query),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hint: WholeWords.oneLine(
                      child: Text(
                        l10n.appLanguageSearchHint,
                        style: Theme.of(
                          context,
                        ).textTheme.bodyLarge?.copyWith(color: context.colors.onSurfaceVariant),
                      ),
                    ),
                    filled: true,
                    fillColor: context.colors.surfaceContainerHigh,
                    prefixIcon: const Icon(AppIcons.search),
                    border: const OutlineInputBorder(
                      borderRadius: AppRadii.pillRadius,
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
            if (matches.isEmpty)
              EmptyState(
                icon: AppIcons.translate,
                title: l10n.appLanguageNoMatch(_query.trim()),
                message: l10n.appLanguageNoMatchHint,
              )
            else
              OptionList(
                children: [
                  for (final locale in matches)
                    _LanguageRow(
                      value: locale.toLanguageTag(),
                      title: ownLanguageName(locale),
                      subtitle: shownLanguageName(locale, l10n),
                      locale: locale,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  /// With fewer languages than this the list fits on screen, so there is no search field.
  static const int _searchFromLanguageCount = 6;

  /// The radio value of "Phone's language" (no language tag is empty).
  static const String _phoneValue = '';
}

/// One radio row: an optional icon, the name, the name in the app's language below, and the
/// radio on the right. A language's own name is marked with its locale, so a screen reader
/// reads it in that language.
class _LanguageRow extends StatelessWidget {
  const _LanguageRow({
    required this.value,
    required this.title,
    required this.subtitle,
    this.icon,
    this.locale,
  });

  final String value;
  final String title;
  final String subtitle;
  final IconData? icon;
  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    final group = RadioGroup.maybeOf<String>(context);
    return OptionRadioRow<String>(
      value: value,
      isPicked: group?.groupValue == value,
      icon: icon,
      title: title,
      titleLocale: locale,
      subtitle: subtitle,
      onPicked: (language) => group?.onChanged(language),
    );
  }
}
