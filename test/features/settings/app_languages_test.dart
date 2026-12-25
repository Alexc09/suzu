import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/settings/app_language_page.dart';
import 'package:music_player/features/settings/app_languages.dart';
import 'package:music_player/features/settings/whats_new/whats_new.dart';
import 'package:music_player/features/settings/whats_new/whats_new_page.dart';

import '../../core/ui_test_kit.dart';

const Map<String, String> _ownNames = {
  'en': 'English',
  'de': 'Deutsch',
  'es': 'Español',
  'fr': 'Français',
  'hi': 'हिन्दी',
  'id': 'Bahasa Indonesia',
  'ja': '日本語',
  'ko': '한국어',
  'pt': 'Português (Brasil)',
  'ru': 'Русский',
  'zh': '简体中文',
};

void main() {
  setUpAll(loadAppFonts);

  test('a phone in a country variant gets the language the app has', () {
    final phones = {
      const Locale('pt', 'PT'): 'pt',
      const Locale('zh', 'TW'): 'zh',
      const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant', countryCode: 'TW'): 'zh',
      const Locale('es', 'MX'): 'es',
      const Locale('sv', 'SE'): 'en',
    };
    for (final MapEntry(key: phone, value: language) in phones.entries) {
      expect(phoneAppLanguage([phone]).languageCode, language, reason: '$phone');
      // The app itself follows the phone through Flutter (MusicPlayerApp has no locale then).
      expect(
        basicLocaleListResolution([phone], AppLocalizations.supportedLocales).languageCode,
        language,
        reason: '$phone',
      );
    }
    expect(phoneAppLanguage(const [Locale('sv'), Locale('pt', 'PT')]).languageCode, 'pt');
  });

  testWidgets('the language page lists every language by its own name', (tester) async {
    usePhoneWindow(tester, size: const Size(412, 2000));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore())],
        child: themedApp(const AppLanguagePage()),
      ),
    );
    await tester.pumpAndSettle();
    expect({
      for (final locale in appLanguages) locale.languageCode: ownLanguageName(locale),
    }, _ownNames);
    for (final name in _ownNames.values) {
      // English is also the name in the app's language.
      expect(find.text(name), name == 'English' ? findsNWidgets(2) : findsOneWidget, reason: name);
    }
  });

  testWidgets("What's new shows English where a change has no translation", (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          whatsNewProvider.overrideWith(
            (ref) async => const [
              WhatsNewRelease(
                version: '1.1',
                changes: [
                  {'en': 'Kept', 'de': 'Behalten'},
                  {'en': 'Only English'},
                ],
              ),
            ],
          ),
        ],
        child: themedApp(const WhatsNewPage(), locale: const Locale('de')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Behalten'), findsOneWidget);
    expect(find.text('Only English'), findsOneWidget);
    expect(find.text('Kept'), findsNothing);
  });
}
