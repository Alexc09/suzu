import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/feature_tour/all_features_page.dart';
import 'package:music_player/app/feature_tour/feature_list.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/data/sound/sound_effect.dart';

import '../../core/ui_test_kit.dart';

final _l10n = AppLocalizationsEn();

void main() {
  setUpAll(loadAppFonts);

  for (final variant in themeVariants) {
    testWidgets('lists every feature with its line: ${variant.name}', (tester) async {
      // So tall that the lazy list builds every card, also at 200% text.
      usePhoneWindow(tester, size: const Size(360, 9000));
      await tester.pumpWidget(
        themedApp(
          const AllFeaturesPage(),
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      final groups = featureGroups(_l10n);
      final count = groups.expand((group) => group.features).length;
      expect(find.text('What Suzu can do, in $count features.'), findsOneWidget);
      for (final group in groups) {
        expect(find.text(group.label), findsOneWidget);
        for (final feature in group.features) {
          expect(find.text(feature.name), findsWidgets);
          expect(find.text(feature.line), findsOneWidget);
        }
      }
      expect(tester.takeException(), isNull);
    });
  }

  test('the numbers in the texts are the app’s own', () {
    final corrections =
        (jsonDecode(File('assets/autoeq/autoeq.json').readAsStringSync()) as Map)['models'] as List;
    final written = corrections.length.toString().replaceFirstMapped(
      RegExp(r'(\d{3})$'),
      (thousands) => ',${thousands[1]}',
    );
    expect(_l10n.featureEqualizerLine, contains('$written headphone corrections'));

    expect(SoundEffect.values, hasLength(11));
    expect(_l10n.featureEffectsLine, startsWith('Eleven effects'));
    expect(_l10n.featureTourEffectsText, contains('eleven effects'));

    expect(AppLocalizations.supportedLocales, hasLength(11));
    expect(_l10n.featureLanguagesName, startsWith('Eleven'));

    const plainThemes = {
      AppThemeChoice.system,
      AppThemeChoice.light,
      AppThemeChoice.dark,
      AppThemeChoice.amoledBlack,
    };
    expect(AppThemeChoice.values.toSet().difference(plainThemes), hasLength(4));
    expect(_l10n.featureThemesLine, contains('four pastel themes'));
  });
}
