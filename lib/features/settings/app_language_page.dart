import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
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
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: AppSizes.topBarHeight,
        title: Text(l10n.settingsAppLanguage, style: context.appText.pageBarTitle),
      ),
      body: RadioGroup<String>(
        groupValue: picked?.toLanguageTag() ?? _phoneValue,
        onChanged: (value) =>
            settings.setAppLanguage(value == null || value == _phoneValue ? null : value),
        child: ListView(
          padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.xl),
          children: [
            const SizedBox(height: AppSpacing.md),
            _Group(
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
                    hintText: l10n.appLanguageSearchHint,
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
              _Group(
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

/// A rounded block of rows like a settings group, without its label.
class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: context.colors.surfaceContainer,
      borderRadius: AppRadii.cardRadius,
    ),
    child: Material(
      type: MaterialType.transparency,
      child: Column(children: children),
    ),
  );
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

  /// Design `.stg-lang { min-height: 60px }` (tonal-settings.css:78).
  static const double _minHeight = 60;
  static const double _verticalPadding = 10;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isPicked = RadioGroup.maybeOf<String>(context)?.groupValue == value;
    return MergeSemantics(
      child: InkWell(
        onTap: () => RadioGroup.maybeOf<String>(context)?.onChanged(value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _minHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: _verticalPadding,
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, color: colors.onSurfaceVariant),
                  const SizedBox(width: AppSpacing.lg),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        locale: locale,
                        style: context.appText.rowTitle.copyWith(color: colors.onSurface),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: context.appText.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                // The design's 20 dp radio (`.xp-radio`, tonal-settings.css:80-82); the Radio
                // stays for its screen-reader and keyboard behaviour, drawn at that size.
                Radio<String>(
                  value: value,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                  fillColor: WidgetStatePropertyAll(
                    isPicked ? colors.primary : colors.onSurfaceVariant,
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
